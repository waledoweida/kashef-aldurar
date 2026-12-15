import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics.dart';

/// هدف التحدّي: مليون صلاة على النبي ﷺ
const salawatGoal = 1000000;

/// الأهداف اليومية الجاهزة، وجنبها خانة «حدد هدفك» لأي رقم تاني
const salawatDailyTargets = [100, 300, 500, 1000];

/// أكبر هدف يومي يقدر المستخدم يكتبه
const salawatMaxDailyTarget = 100000;

/// محطات في الطريق للمليون: لما يعدّي واحدة الشاشة بتفرح معاه
const salawatMilestones = [1000, 10000, 100000, 250000, 500000, 750000, salawatGoal];

/// صيغة الصلاة اللي بتظهر على الزرار. القصيرة هي اللي صاحب التطبيق اختارها
/// («اللهم صلِّ وسلم وبارك على سيدنا محمد»)، والكاملة منقولة بالحرف من حصن المسلم
/// (assets/data/hisn.json، الصيغة 23.1، البخاري ومسلم).
class SalawatForm {
  final String id;
  final String text;
  const SalawatForm(this.id, this.text);
}

const salawatForms = [
  SalawatForm('short', 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ'),
  SalawatForm('ibrahimi',
      'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ، وَعَلَى آلِ مُحَمَّدٍ، كَمَا صَلَّيتَ عَلَى إِبْرَاهِيمَ، وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ، اللَّهُمَّ بَارِكْ عَلَى مُحَمَّدٍ وَعَلَى آلِ مُحَمَّدٍ، كَمَا بَارَكْتَ عَلَى إِبْرَاهِيمَ وَعَلَى آلِ إِبْرَاهِيمَ، إِنَّكَ حَمِيدٌ مَجِيدٌ'),
];

/// تحدّي المليون صلاة على النبي ﷺ. العدّ شخصي ومحفوظ على الموبايل بس، ومش بيتبعت لأي حد.
/// السجل يوم بيوم لآخر سنتين عشان الإحصائيات (النهارده، امبارح، الشهر ده، الشهر اللي فات...).
class SalawatStore extends ChangeNotifier {
  final SharedPreferences prefs;
  DateTime Function() clock;
  SalawatStore(this.prefs, {this.clock = DateTime.now});

  static const keepDays = 731;

  int get total => prefs.getInt('sw_total') ?? 0;

  /// كام مرة خلّص المليون (بعد المليون التحدّي بيكمّل في مليون جديد)
  int get millions => total ~/ salawatGoal;

  /// العدّ في المليون الحالي
  int get inCurrent => total % salawatGoal;
  double get progress => inCurrent / salawatGoal;
  int get remaining => salawatGoal - inCurrent;

  int get dailyTarget => prefs.getInt('sw_target') ?? 100;
  Future<void> setDailyTarget(int t) async {
    await prefs.setInt('sw_target', t.clamp(1, salawatMaxDailyTarget));
    notifyListeners();
  }

  bool get sound => prefs.getBool('sw_sound') ?? true;
  bool get vibrate => prefs.getBool('sw_vibrate') ?? true;
  Future<void> setSound(bool v) async {
    await prefs.setBool('sw_sound', v);
    notifyListeners();
  }

  Future<void> setVibrate(bool v) async {
    await prefs.setBool('sw_vibrate', v);
    notifyListeners();
  }

  SalawatForm get form =>
      salawatForms.firstWhere((f) => f.id == prefs.getString('sw_form'), orElse: () => salawatForms.first);
  Future<void> setForm(String id) async {
    await prefs.setString('sw_form', id);
    notifyListeners();
  }

  /// ضغطة صلاة. بترجّع المحطة اللي اتعدّت (1000، 10000...) أو null.
  Future<int?> tap() async {
    final before = total;
    final after = before + 1;
    await prefs.setInt('sw_total', after);
    final hist = _history();
    final day = Analytics.day(clock());
    hist[day] = (hist[day] ?? 0) + 1;
    await _saveHistory(hist);
    notifyListeners();
    return milestoneBetween(before, after);
  }

  /// المحطة اللي اتعدّت بين رقمين، والمليون التاني والتالت بيتحسبوا محطات برضه
  static int? milestoneBetween(int before, int after) {
    if (after > 0 && after % salawatGoal == 0) return after;
    final b = before % salawatGoal, a = after % salawatGoal;
    for (final m in salawatMilestones) {
      if (m < salawatGoal && b < m && a >= m) return before - b + m;
    }
    return null;
  }

  /// أكبر محطة وصلها (للعرض)
  bool reached(int milestone) => total >= milestone;

  // ---------- السجل ----------

  Map<String, int>? _cache;

  Map<String, int> _history() {
    if (_cache != null) return _cache!;
    try {
      final raw = prefs.getString('sw_hist');
      if (raw == null) return _cache = {};
      return _cache = (jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()));
    } catch (_) {
      return _cache = {};
    }
  }

  Future<void> _saveHistory(Map<String, int> h) {
    final oldest = Analytics.day(_daysAgo(keepDays));
    h.removeWhere((day, _) => day.compareTo(oldest) < 0);
    _cache = h;
    return prefs.setString('sw_hist', jsonEncode(h));
  }

  DateTime _daysAgo(int n) {
    final now = clock();
    return DateTime(now.year, now.month, now.day - n);
  }

  int countOn(int daysAgo) => _history()[Analytics.day(_daysAgo(daysAgo))] ?? 0;
  int get today => countOn(0);
  int get yesterday => countOn(1);

  /// مجموع آخر [days] يوم ومعاهم النهارده
  int lastDays(int days) {
    var sum = 0;
    for (var i = 0; i < days; i++) {
      sum += countOn(i);
    }
    return sum;
  }

  /// الشهر الميلادي ده من أوله لحد النهارده
  int get thisMonth => _month(0);

  /// الشهر اللي فات كله
  int get lastMonth => _month(1);

  int _month(int back) {
    final now = clock();
    final first = DateTime(now.year, now.month - back, 1);
    final prefix = Analytics.day(first).substring(0, 7);
    var sum = 0;
    _history().forEach((day, n) {
      if (day.startsWith(prefix)) sum += n;
    });
    return sum;
  }

  /// آخر [days] يوم من الأقدم للنهارده
  List<int> daily(int days) => [for (var i = days - 1; i >= 0; i--) countOn(i)];

  /// أيام ورا بعض فيها صلاة؛ لو النهارده لسه فاضي بنعدّ من امبارح
  int get streak {
    final start = today > 0 ? 0 : 1;
    var n = 0;
    while (start + n < keepDays && countOn(start + n) > 0) {
      n++;
    }
    return n;
  }

  /// أيام ورا بعض وصل فيها الهدف اليومي
  int get goalStreak {
    final t = dailyTarget;
    final start = today >= t ? 0 : 1;
    var n = 0;
    while (start + n < keepDays && countOn(start + n) >= t) {
      n++;
    }
    return n;
  }

  int get bestDay {
    var best = 0;
    for (var i = 0; i < 365; i++) {
      final c = countOn(i);
      if (c > best) best = c;
    }
    return best;
  }

  /// بمعدّل آخر 30 يوم، هيخلّص المليون الحالي بعد كام يوم (null لو مفيش عدّ)
  /// كام صلاة في اليوم محتاجها عشان المليون الحالي يخلص في سنة
  int get perDayForYear => (remaining / 365).ceil();

  int? daysToGoal() {
    final avg = lastDays(30) / 30;
    if (avg <= 0) return null;
    return (remaining / avg).ceil();
  }
}
