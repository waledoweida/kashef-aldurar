import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// عدّادات استخدام مجهولة للوحة التحكم.
/// بتتجمّع على الموبايل طول اليوم وتتبعت مرة واحدة بعد ما اليوم يخلص كمستند واحد
/// usage/<رقم تثبيت عشوائي>_<التاريخ>، عشان:
/// - مفيش طلب نت مع كل ضغطة (بطارية ونت أقل، وشغال من غير نت).
/// - مفيش أي بيانات شخصية: أسماء مميزات وأرقام بس، ورقم التثبيت عشوائي ومش مربوط بحد.
class Analytics {
  static const _prefix = 'an_';

  /// feat = فتح ميزة، act = فعل جوه ميزة، err = عطل (crash_reporter.dart)
  static const groups = {'feat', 'act', 'err'};

  /// حد أقصى للمفاتيح في كل مجموعة: قواعد Firestore بترفض أي حاجة أكبر،
  /// فلو عدّينا الحد المستند كله هيترفض ونخسر اليوم كله.
  static const maxKeys = 40;

  static SharedPreferences? _prefs;

  static String day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String clean(String key) {
    final k = key.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    return k.length > 30 ? k.substring(0, 30) : k;
  }

  static Future<void> count(String group, String key) async {
    if (!groups.contains(group) || key.isEmpty) return;
    try {
      final p = _prefs ??= await SharedPreferences.getInstance();
      final k = '$_prefix${day(DateTime.now())}';
      final data = _decode(p.getString(k));
      final g = (data[group] ??= <String, dynamic>{}) as Map<String, dynamic>;
      final name = clean(key);
      if (!g.containsKey(name) && g.length >= maxKeys) return;
      g[name] = ((g[name] as num?)?.toInt() ?? 0) + 1;
      await p.setString(k, jsonEncode(data));
    } catch (_) {
      // العدّاد عمره ما يوقّع التطبيق
    }
  }

  static Future<void> feature(String id) => count('feat', id);
  static Future<void> action(String featureId, String what) => count('act', '${featureId}_$what');
  static Future<void> error(String key) => count('err', key);

  /// يرجّع عدّادات النهارده (للاختبارات)
  static Future<Map<String, dynamic>> today() async {
    final p = _prefs ??= await SharedPreferences.getInstance();
    return _decode(p.getString('$_prefix${day(DateTime.now())}'));
  }

  static Map<String, dynamic> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      return (jsonDecode(raw) as Map).cast<String, dynamic>();
    } catch (_) {
      return {};
    }
  }

  /// بيبعت الأيام اللي خلصت ويمسحها. بيتنادى مرة عند فتح التطبيق.
  static Future<void> flush({required String installId, required String version, required bool firebaseReady}) async {
    if (!firebaseReady) return;
    try {
      final p = _prefs ??= await SharedPreferences.getInstance();
      final today = day(DateTime.now());
      // أيام أقدم من أسبوع مالهاش قيمة في الإحصائيات، فبنمسحها بدل ما تتراكم
      final cutoff = day(DateTime.now().subtract(const Duration(days: 7)));
      final keys = p.getKeys().where((k) => k.startsWith(_prefix)).toList()..sort();
      for (final k in keys) {
        final d = k.substring(_prefix.length);
        if (d == today) continue;
        final data = _decode(p.getString(k));
        if (d.compareTo(cutoff) >= 0 && data.isNotEmpty && d.length == 10) {
          final doc = <String, dynamic>{'d': d, 'v': version};
          for (final g in groups) {
            final m = data[g];
            if (m is Map && m.isNotEmpty) doc[g] = m;
          }
          try {
            await FirebaseFirestore.instance.collection('usage').doc('${installId}_$d').set(doc);
          } on FirebaseException catch (e) {
            // اتبعت قبل كده أو مرفوض: إعادة المحاولة مش هتفرق. غير كده (زي النت) نسيبه للمرة الجاية
            if (e.code != 'permission-denied' && e.code != 'already-exists') rethrow;
          }
        }
        await p.remove(k);
      }
    } catch (_) {
      // من غير نت: هيتبعت المرة الجاية
    }
  }
}
