import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics.dart';

/// الأذكار المتاحة في السبحة. الـ id ثابت لأنه اسم الحقل في Firestore ولوحة التحكم.
class Dhikr {
  final String id;
  final String ar;
  final String en;
  const Dhikr(this.id, this.ar, this.en);
}

const tasbeehList = [
  Dhikr('subhan', 'سُبْحَانَ اللَّهِ', 'Subhan Allah'),
  Dhikr('hamd', 'الْحَمْدُ لِلَّهِ', 'Alhamdulillah'),
  Dhikr('takbir', 'اللَّهُ أَكْبَرُ', 'Allahu Akbar'),
  Dhikr('tahlil', 'لَا إِلَهَ إِلَّا اللَّهُ', 'La ilaha illa Allah'),
  Dhikr('istighfar', 'أَسْتَغْفِرُ اللَّهَ', 'Astaghfirullah'),
  Dhikr('subhan_bihamdih', 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ', 'Subhan Allahi wa bihamdih'),
  Dhikr('salat', 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ', 'Salawat on the Prophet ﷺ'),
  Dhikr('hawqala', 'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ', 'La hawla wa la quwwata illa billah'),
];

/// أهداف الدورة اللي المستخدم يختار منها (0 = من غير هدف)
const tasbeehTargets = [33, 100, 1000, 0];

/// أقصى عدد بيتبعت في كتابة واحدة. قواعد Firestore بترفض أي زيادة أكبر من كده،
/// فده بيمنع حد يزوّر العدّاد بمليون مرة واحدة، والمستخدم العادي عمره ما يوصله في 20 ثانية.
const maxBatch = 2000;

/// السبحة المليونية: العدّ نفسه على الموبايل وفوري ومن غير نت.
/// التسبيحات اللي لسه ما اتبعتتش بتتحفظ في pending وتتجمّع للعدّاد العام كل شوية،
/// عشان كل ضغطة ماتبقاش طلب نت (تقيل على البطارية وعلى فاتورة Firebase).
class TasbeehStore extends ChangeNotifier {
  final SharedPreferences prefs;
  final bool firebaseReady;

  TasbeehStore(this.prefs, {required this.firebaseReady});

  String get dhikrId => prefs.getString('tb_dhikr') ?? tasbeehList.first.id;
  Dhikr get dhikr => tasbeehList.firstWhere((d) => d.id == dhikrId, orElse: () => tasbeehList.first);
  int get target => prefs.getInt('tb_target') ?? 33;

  /// عدّاد الدورة الحالية (بيتصفّر لما يوصل للهدف)
  int get round => prefs.getInt('tb_round') ?? 0;
  int get rounds => prefs.getInt('tb_rounds') ?? 0;
  int get lifetime => prefs.getInt('tb_life') ?? 0;
  int get today => prefs.getString('tb_day') == Analytics.day(DateTime.now()) ? (prefs.getInt('tb_today') ?? 0) : 0;
  int perDhikr(String id) => _map('tb_per')[id] ?? 0;
  int get pendingTotal => _map('tb_pending').values.fold(0, (a, b) => a + b);

  /// آخر رقم عام وصلنا من السيرفر (محفوظ عشان يظهر حتى من غير نت)
  int get globalTotal => prefs.getInt('tb_global') ?? 0;
  int get goal => prefs.getInt('tb_goal') ?? 1000000;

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
    var r = round + 1;
    var done = false;
    if (target > 0 && r >= target) {
      done = true;
      r = 0;
      await prefs.setInt('tb_rounds', rounds + 1);
    }
    await prefs.setInt('tb_round', r);
    await prefs.setInt('tb_life', lifetime + 1);
    final d = Analytics.day(DateTime.now());
    await prefs.setInt('tb_today', today + 1);
    await prefs.setString('tb_day', d);
    final per = _map('tb_per')..update(id, (v) => v + 1, ifAbsent: () => 1);
    await _setMap('tb_per', per);
    final pending = _map('tb_pending')..update(id, (v) => v + 1, ifAbsent: () => 1);
    await _setMap('tb_pending', pending);
    notifyListeners();
    return done;
  }

  Future<void> setDhikr(String id) async {
    await prefs.setString('tb_dhikr', id);
    await prefs.setInt('tb_round', 0);
    notifyListeners();
  }

  Future<void> setTarget(int t) async {
    await prefs.setInt('tb_target', t);
    await prefs.setInt('tb_round', 0);
    notifyListeners();
  }

  Future<void> resetRound() async {
    await prefs.setInt('tb_round', 0);
    notifyListeners();
  }

  /// يقسّم المعلّق لدفعات كل واحدة ≤ maxBatch (للاختبار والإرسال)
  static List<Map<String, int>> batches(Map<String, int> pending) {
    final out = <Map<String, int>>[];
    var current = <String, int>{};
    var size = 0;
    pending.forEach((id, n) {
      var left = n;
      while (left > 0) {
        final room = maxBatch - size;
        final take = left < room ? left : room;
        if (take == 0) {
          out.add(current);
          current = {};
          size = 0;
          continue;
        }
        current[id] = (current[id] ?? 0) + take;
        size += take;
        left -= take;
      }
    });
    if (current.isNotEmpty) out.add(current);
    return out;
  }

  bool _flushing = false;

  /// يبعت المعلّق للعدّاد العام. لو النت مش موجود بيفضل محفوظ للمرة الجاية.
  Future<void> flush() async {
    if (!firebaseReady || _flushing) return;
    final pending = _map('tb_pending');
    if (pending.isEmpty) return;
    _flushing = true;
    try {
      final doc = FirebaseFirestore.instance.collection('tasbeeh').doc('global');
      for (final b in batches(pending)) {
        final total = b.values.fold(0, (a, c) => a + c);
        // merge بدل update عشان أول تسبيحة في الدنيا تنشئ المستند لو لسه مش موجود
        await doc.set({
          'total': FieldValue.increment(total),
          'by': {for (final e in b.entries) e.key: FieldValue.increment(e.value)},
        }, SetOptions(merge: true)).timeout(const Duration(seconds: 15));
        // نشيل اللي اتبعت بس، عشان لو النت قطع في النص مانبعتش حاجة مرتين ولا نضيّع حاجة
        final left = _map('tb_pending');
        b.forEach((id, n) {
          final v = (left[id] ?? 0) - n;
          if (v > 0) {
            left[id] = v;
          } else {
            left.remove(id);
          }
        });
        await _setMap('tb_pending', left);
      }
    } catch (_) {
      // مفيش نت أو السيرفر رفض: نحاول تاني بعدين
    } finally {
      _flushing = false;
      notifyListeners();
    }
  }

  StreamSubscription? _sub;

  /// متابعة العدّاد العام لايف وإحنا في الشاشة بس (مش طول الوقت عشان الفاتورة)
  void listenGlobal() {
    if (!firebaseReady || _sub != null) return;
    try {
      _sub = FirebaseFirestore.instance.collection('tasbeeh').doc('global').snapshots().listen((s) {
        final d = s.data();
        if (d == null) return;
        final t = (d['total'] as num?)?.toInt();
        final g = (d['goal'] as num?)?.toInt();
        if (t != null) prefs.setInt('tb_global', t);
        if (g != null && g > 0) prefs.setInt('tb_goal', g);
        notifyListeners();
      }, onError: (_) {});
    } catch (_) {}
  }

  void stopListening() {
    _sub?.cancel();
    _sub = null;
  }
}
