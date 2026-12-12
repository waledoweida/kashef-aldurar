import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'content.dart';

/// تعديلات المحتوى من لوحة التحكم (waledoweida.com/kashef-admin ← المحتوى).
///
/// اللوحة بتحفظ الملف كله في `content/<file>` (حقل `data` = نفس شكل `assets/data/<file>.json`)
/// وبتكتب وقت الحفظ في `settings/app.contentVersions.<file>`. التطبيق بيقارن الرقم ده باللي عنده،
/// ويجيب الملف بس لما يتغير، ويحفظه على الموبايل عشان يشتغل من غير نت.
/// رقم 0 معناه «رجّع نسخة التطبيق»: التطبيق بيمسح النسخة المحفوظة ويرجع للملف اللي جواه.
class ContentRemote {
  static const files = ['adhkar', 'hisn', 'nawawi'];

  static String _dataKey(String f) => 'content_override_$f';
  static String _versionKey(String f) => 'content_override_v_$f';

  /// بيحط النسخ المحفوظة على الموبايل قبل ما أي شاشة تفتح
  static void load(SharedPreferences p) {
    for (final f in files) {
      final raw = p.getString(_dataKey(f));
      if (raw != null && ContentRepo.validOverride(f, raw)) ContentRepo.setOverride(f, raw);
    }
  }

  /// بيجيب الملفات اللي رقمها في اللوحة اتغير. أي خطأ (مفيش نت، ملف بايظ) بيسيب النسخة اللي عنده زي ما هي.
  static Future<void> sync(
    SharedPreferences p,
    Map<String, int> versions, {
    Future<String?> Function(String file)? fetch,
  }) async {
    for (final f in files) {
      final want = versions[f] ?? 0;
      final have = p.getInt(_versionKey(f)) ?? 0;
      if (want == have) continue;
      if (want <= 0) {
        await p.remove(_dataKey(f));
        await p.remove(_versionKey(f));
        ContentRepo.setOverride(f, null);
        continue;
      }
      try {
        final raw = await (fetch ?? _fetch)(f);
        if (raw == null || !ContentRepo.validOverride(f, raw)) continue;
        await p.setString(_dataKey(f), raw);
        await p.setInt(_versionKey(f), want);
        ContentRepo.setOverride(f, raw);
      } catch (_) {}
    }
  }

  static Future<String?> _fetch(String file) async {
    final doc =
        await FirebaseFirestore.instance.collection('content').doc(file).get().timeout(const Duration(seconds: 20));
    final data = doc.data()?['data'];
    return data is String ? data : null;
  }
}
