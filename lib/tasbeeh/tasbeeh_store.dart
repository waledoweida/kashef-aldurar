import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics.dart';

/// ذكر في السبحة. الأذكار الافتراضية ليها id ثابت، والأذكار اللي المستخدم بيضيفها بتبدأ بـ c_
class Dhikr {
  final String id;
  final String ar;
  final String en;
  final bool custom;
  const Dhikr(this.id, this.ar, this.en, {this.custom = false});

  /// ذكر المستخدم بيتكتب مرة واحدة ويظهر زي ما هو في اللغتين
  Dhikr.mine(this.id, String text)
      : ar = text,
        en = text,
        custom = true;
}

const tasbeehList = [
  Dhikr('subhan', 'سُبْحَانَ اللَّهِ', 'Subhan Allah'),
  Dhikr('hamd', 'الْحَمْدُ لِلَّهِ', 'Alhamdulillah'),
  Dhikr('takbir', 'اللَّهُ أَكْبَرُ', 'Allahu Akbar'),
  Dhikr('tahlil', 'لَا إِلَهَ إِلَّا اللَّهُ', 'La ilaha illa Allah'),
  Dhikr('istighfar', 'أَسْتَغْفِرُ اللَّهَ', 'Astaghfirullah'),
  Dhikr('subhan_bihamdih', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'Subhan Allahi wa bihamdih'),
  Dhikr('salat', 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ', 'Salawat on the Prophet ﷺ'),
  Dhikr('hawqala', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', 'La hawla wa la quwwata illa billah'),
];

/// أهداف الدورة اللي المستخدم يختار منها (0 = من غير هدف)
const tasbeehTargets = [33, 100, 1000, 0];

/// أطول ذكر ممكن المستخدم يكتبه
const maxDhikrLength = 200;

/// السجل بيفضل سنتين: كفاية لإحصائية السنة، ومش بيكبر على الموبايل
const keepDays = 731;

/// فترات الإحصائيات
enum StatsPeriod { today, yesterday, week, month, year }

/// السبحة: كل حاجة على موبايل المستخدم بس، ومفيش أي عدّ بيتبعت أو بيتجمع مع حد تاني.
/// كل ذكر ليه عدّاد دورة خاص بيه، وكل يوم بيتسجل عدّ كل ذكر فيه لوحده عشان الإحصائيات.
class TasbeehStore extends ChangeNotifier {
  final SharedPreferences prefs;

  /// الساعة: بتتغيّر في الاختبارات بس
  DateTime Function() clock;

  TasbeehStore(this.prefs, {this.clock = DateTime.now}) {
    // عدّ قديم كان مستني يتبعت للعدّاد العام: مابقاش له لازمة
    for (final k in ['tb_pending', 'tb_global', 'tb_goal', 'tb_round', 'tb_today', 'tb_day']) {
      prefs.remove(k);
    }
  }

  // ---------- الأذكار ----------

  List<Dhikr> get customList {
    try {
      final raw = prefs.getString('tb_custom');
      if (raw == null) return const [];
      return [
        for (final e in jsonDecode(raw) as List)
          if (e is Map && e['id'] is String && e['text'] is String) Dhikr.mine(e['id'] as String, e['text'] as String),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _saveCustom(List<Dhikr> list) => prefs.setString(
      'tb_custom',
      jsonEncode([
        for (final d in list) {'id': d.id, 'text': d.ar}
      ]));

  /// الأذكار الافتراضية وبعدها أذكار المستخدم
  List<Dhikr> get all => [...tasbeehList, ...customList];

  Dhikr? byId(String id) {
    for (final d in all) {
      if (d.id == id) return d;
    }
    return null;
  }

  String get dhikrId {
    final id = prefs.getString('tb_dhikr');
    return id != null && byId(id) != null ? id : tasbeehList.first.id;
  }

  Dhikr get dhikr => byId(dhikrId)!;

  static String _norm(String s) => s.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// السبب لو الذكر مايتقبلش ('empty' أو 'duplicate')، أو null لو تمام
  String? problem(String text, {String? except}) {
    final t = _norm(text);
    if (t.isEmpty) return 'empty';
    if (all.any((d) => d.id != except && (_norm(d.ar) == t || _norm(d.en) == t))) return 'duplicate';
    return null;
  }

  static String _clip(String text) {
    final t = _norm(text);
    return t.length > maxDhikrLength ? t.substring(0, maxDhikrLength) : t;
  }

  /// يضيف ذكر جديد ويختاره. يرجّع null لو الذكر فاضي أو مكرر
  Future<Dhikr?> addCustom(String text) async {
    if (problem(text) != null) return null;
    final d = Dhikr.mine('c_${clock().microsecondsSinceEpoch}', _clip(text));
    await _saveCustom([...customList, d]);
    await setDhikr(d.id);
    return d;
  }

  Future<bool> editCustom(String id, String text) async {
    if (problem(text, except: id) != null) return false;
    await _saveCustom([for (final d in customList) d.id == id ? Dhikr.mine(id, _clip(text)) : d]);
    notifyListeners();
    return true;
  }

  /// بيمسح ذكر من أذكار المستخدم ومعاه كل عدّه
  Future<void> removeCustom(String id) async {
    await _saveCustom(customList.where((d) => d.id != id).toList());
    final per = _map('tb_per');
    await prefs.setInt('tb_life', lifetime - (per.remove(id) ?? 0));
    await _setMap('tb_per', per);
    await _setMap('tb_round_by', _map('tb_round_by')..remove(id));
    final hist = _history();
    for (final day in hist.values) {
      day.remove(id);
    }
    hist.removeWhere((_, v) => v.isEmpty);
    await _saveHistory(hist);
    if (prefs.getString('tb_dhikr') == id) await prefs.remove('tb_dhikr');
    notifyListeners();
  }

  // ---------- العدّ ----------

  int get target => prefs.getInt('tb_target') ?? 33;

  /// عدّاد الدورة الحالية للذكر المختار (كل ذكر ليه دورته، وبيتصفّر لما يوصل للهدف)
  int get round => roundOf(dhikrId);
  int roundOf(String id) => _map('tb_round_by')[id] ?? 0;
  int get rounds => prefs.getInt('tb_rounds') ?? 0;
  int get lifetime => prefs.getInt('tb_life') ?? 0;
  int perDhikr(String id) => _map('tb_per')[id] ?? 0;

  Map<String, int> _map(String key) {
    try {
      final raw = prefs.getString(key);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _setMap(String key, Map<String, int> m) => prefs.setString(key, jsonEncode(m));

  /// ضغطة تسبيح. يرجّع true لو الدورة خلصت (عشان الشاشة تهتز اهتزازة مختلفة).
  Future<bool> tap() async {
    final id = dhikrId;
    var r = roundOf(id) + 1;
    var done = false;
    if (target > 0 && r >= target) {
      done = true;
      r = 0;
      await prefs.setInt('tb_rounds', rounds + 1);
    }
    await _setMap('tb_round_by', _map('tb_round_by')..[id] = r);
    await prefs.setInt('tb_life', lifetime + 1);
    await _setMap('tb_per', _map('tb_per')..update(id, (v) => v + 1, ifAbsent: () => 1));
    final hist = _history();
    (hist[Analytics.day(clock())] ??= {}).update(id, (v) => v + 1, ifAbsent: () => 1);
    await _saveHistory(hist);
    notifyListeners();
    return done;
  }

  Future<void> setDhikr(String id) async {
    await prefs.setString('tb_dhikr', id);
    notifyListeners();
  }

  Future<void> setTarget(int t) async {
    await prefs.setInt('tb_target', t);
    await prefs.remove('tb_round_by');
    notifyListeners();
  }

  Future<void> resetRound() async {
    await _setMap('tb_round_by', _map('tb_round_by')..remove(dhikrId));
    notifyListeners();
  }

  // ---------- السجل والإحصائيات ----------

  Map<String, Map<String, int>>? _cache;

  /// {يوم: {ذكر: عدد}}
  Map<String, Map<String, int>> _history() {
    if (_cache != null) return _cache!;
    try {
      final raw = prefs.getString('tb_hist');
      if (raw == null) return _cache = {};
      return _cache = (jsonDecode(raw) as Map)
          .map((day, v) => MapEntry('$day', (v as Map).map((id, n) => MapEntry('$id', (n as num).toInt()))));
    } catch (_) {
      return _cache = {};
    }
  }

  Future<void> _saveHistory(Map<String, Map<String, int>> h) {
    final oldest = Analytics.day(_daysAgo(keepDays));
    h.removeWhere((day, _) => day.compareTo(oldest) < 0);
    _cache = h;
    return prefs.setString('tb_hist', jsonEncode(h));
  }

  DateTime _daysAgo(int n) {
    final now = clock();
    return DateTime(now.year, now.month, now.day - n);
  }

  /// عدّ يوم معيّن (daysAgo = 0 النهارده)، لذكر واحد أو لكل الأذكار
  int countOn(int daysAgo, {String? id}) {
    final day = _history()[Analytics.day(_daysAgo(daysAgo))];
    if (day == null) return 0;
    return id == null ? day.values.fold(0, (a, b) => a + b) : (day[id] ?? 0);
  }

  int get today => countOn(0);

  /// الفترة بتبدأ كام يوم من النهارده وطولها كام يوم
  static (int, int) range(StatsPeriod p) => switch (p) {
        StatsPeriod.today => (0, 1),
        StatsPeriod.yesterday => (1, 1),
        StatsPeriod.week => (0, 7),
        StatsPeriod.month => (0, 30),
        StatsPeriod.year => (0, 365),
      };

  int count(StatsPeriod p, {String? id}) {
    final (from, days) = range(p);
    var sum = 0;
    for (var i = from; i < from + days; i++) {
      sum += countOn(i, id: id);
    }
    return sum;
  }

  /// عدّ كل ذكر في الفترة، من الأكتر للأقل، من غير اللي عدّه صفر
  List<(Dhikr, int)> ranking(StatsPeriod p) {
    final out = <(Dhikr, int)>[];
    for (final d in all) {
      final n = count(p, id: d.id);
      if (n > 0) out.add((d, n));
    }
    out.sort((a, b) => b.$2.compareTo(a.$2));
    return out;
  }

  /// عدّ آخر [days] يوم، من الأقدم للنهارده
  List<int> daily(int days, {String? id}) => [for (var i = days - 1; i >= 0; i--) countOn(i, id: id)];

  /// كام يوم ورا بعض فيهم عدّ. لو النهارده لسه مافيهوش، بنعدّ من امبارح عشان السلسلة ماتتقطعش الصبح
  int streak({String? id}) {
    final start = countOn(0, id: id) > 0 ? 0 : 1;
    var n = 0;
    while (start + n < keepDays && countOn(start + n, id: id) > 0) {
      n++;
    }
    return n;
  }

  /// أعلى عدّ في يوم واحد في آخر سنة
  int bestDay({String? id}) {
    var best = 0;
    for (var i = 0; i < 365; i++) {
      final c = countOn(i, id: id);
      if (c > best) best = c;
    }
    return best;
  }
}
