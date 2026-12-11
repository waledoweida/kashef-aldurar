import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// الجسر لكود أندرويد الأصلي (tool/android_kotlin/KashefNative.kt).
/// المنبهات والويدجت والإشعار الثابت معمولين بـ Kotlin عشان يفضلوا شغالين والتطبيق مقفول؛
/// فلاتر بيبعتلهم البيانات بس، وهما اللي بيعرضوها في معادها.
class KashefNative {
  static const _ch = MethodChannel('kashef/native');

  /// أي خطأ هنا (زي تشغيل الاختبارات على الكمبيوتر) مايوقّعش التطبيق
  static Future<T?> _call<T>(String method, [Map<String, dynamic>? args]) async {
    if (kIsWeb) return null;
    try {
      return await _ch.invokeMethod<T>(method, args);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPrayerData({
    required List<Map<String, dynamic>> days,
    required Map<String, String> names,
    required String place,
    required bool alerts,
    required bool pinned,
    required String alertTitle,
    bool adhkarMorning = false,
    bool adhkarEvening = false,
    Map<String, String> adhkarTitles = const {},
  }) =>
      _call('setPrayerData', {
        'days': days,
        'names': names,
        'place': place,
        'alerts': alerts,
        'pinned': pinned,
        'alertTitle': alertTitle,
        'adhkarMorning': adhkarMorning,
        'adhkarEvening': adhkarEvening,
        'adhkarTitles': adhkarTitles,
      });

  /// إجمالي السبحة للويدجت (بيتعرض حتى والتطبيق مقفول)
  static Future<void> setTasbeehWidget({required int mine, required int all, required String label}) =>
      _call('setTasbeehWidget', {'mine': mine, 'all': all, 'label': label});

  /// إشعار فوري (رسالة FCM وصلت والتطبيق مفتوح: Firebase مابيعرضهاش لوحده في الحالة دي)
  static Future<void> showNotification(String title, String body) =>
      _call('showNotification', {'title': title, 'body': body});

  /// مشاركة نص (مش صورة: رسم صورة من الشاشة ممنوع في المشروع). بترجع false لو المشاركة مش متاحة.
  static Future<bool> shareText(String text, {String? subject}) async =>
      await _call<bool>('shareText', {'text': text, 'subject': subject}) ?? false;

  /// يفتح ملف محمّل (كتاب PDF) في التطبيق المناسب على الموبايل. false لو مفيش تطبيق يفتحه.
  static Future<bool> openFile(String path, {String mime = 'application/pdf'}) async =>
      await _call<bool>('openFile', {'path': path, 'mime': mime}) ?? false;

  static Future<void> vibrate(int ms) => _call('vibrate', {'ms': ms});

  /// اسم المكان من خدمة العناوين في الموبايل (من غير أي خدمة خارجية)
  static Future<Map<String, String?>?> placeName(double lat, double lng) async {
    final r = await _call<Map>('placeName', {'lat': lat, 'lng': lng});
    return r?.map((k, v) => MapEntry('$k', v as String?));
  }
}
