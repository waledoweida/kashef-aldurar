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
    bool adhanInSilent = false,
    required bool pinned,
    required String alertTitle,
    String voice = 'system',
    String stopLabel = '',
    String voiceChannelName = '',
    bool adhkarMorning = false,
    bool adhkarEvening = false,
    bool adhkarSalawat = false,
    bool prayerReminders = false,
    bool reminderVoice = true,
    String salawatSound = 'notif',
    String salawatChannelName = '',
    Map<String, String> adhkarTitles = const {},
    Map<String, String> adhkarBodies = const {},
  }) =>
      _call('setPrayerData', {
        'days': days,
        'names': names,
        'place': place,
        'alerts': alerts,
        'adhanInSilent': adhanInSilent,
        'pinned': pinned,
        'alertTitle': alertTitle,
        'voice': voice,
        'stopLabel': stopLabel,
        'voiceChannelName': voiceChannelName,
        'adhkarMorning': adhkarMorning,
        'adhkarEvening': adhkarEvening,
        'adhkarSalawat': adhkarSalawat,
        'prayerReminders': prayerReminders,
        'reminderVoice': reminderVoice,
        'salawatSound': salawatSound,
        'salawatChannelName': salawatChannelName,
        'adhkarTitles': adhkarTitles,
        'adhkarBodies': adhkarBodies,
      });

  /// معاينة صوت أذان من res/raw قبل اختياره. بترجع مدته بالملّي ثانية (null لو الملف مش موجود).
  /// بنشغّله بـ MediaPlayer في أندرويد مش بمشغّل التلاوة، عشان مايقطعش القرآن ولا الإذاعة في الخلفية.
  static Future<int?> previewAdhan(String raw) => _call<int>('previewAdhan', {'raw': raw});

  static Future<void> stopAdhanPreview() => _call('stopAdhanPreview');

  /// اختيار ملف صوت من الموبايل يبقى صوت الأذان. بيرجع اسمه ومدته، أو error
  /// (too_big أكبر من 20 ميجا، not_audio مش صوت، no_picker)، أو null لو المستخدم رجع من غير ما يختار.
  static Future<Map?> pickAdhanFile() => _call<Map>('pickAdhanFile');

  static Future<void> deleteCustomAdhan() => _call('deleteCustomAdhan');

  /// حالة الأذان على الموبايل: هل المنبّه الدقيق مسموح (من غيره ممكن يتأخر دقايق)،
  /// وهل التطبيق مستثنى من توفير البطارية، وهل الإشعارات شغالة. null بره أندرويد.
  static Future<AdhanStatus?> adhanStatus() async {
    final r = await _call<Map>('adhanStatus');
    if (r == null) return null;
    return AdhanStatus(
      exactAlarms: r['exact'] == true,
      battery: r['battery'] == true,
      notifications: r['notifications'] == true,
    );
  }

  /// صفحة «المنبهات والتذكيرات» في الإعدادات (أندرويد 12+)
  static Future<void> openExactAlarmSettings() => _call('openExactAlarmSettings');

  /// صفحة التطبيق في الإعدادات: منها «البطارية» ← «بلا قيود» (وفي شاومي «التشغيل التلقائي»)
  static Future<void> openAppSettings() => _call('openAppSettings');

  static Future<void> openNotificationSettings() => _call('openNotificationSettings');

  /// تجربة الأذان: نفس المنبّه ونفس طريقة التشغيل بتاعة وقت الصلاة، بعد [seconds] ثانية
  static Future<void> testAdhan({required String title, required String body, int seconds = 30}) =>
      _call('testAdhan', {'title': title, 'body': body, 'seconds': seconds});

  /// إجمالي السبحة للويدجت (بيتعرض حتى والتطبيق مقفول)
  static Future<void> setTasbeehWidget({required int mine, required int all, required String label, String sub = ''}) =>
      _call('setTasbeehWidget', {'mine': mine, 'all': all, 'label': label, 'sub': sub});

  /// إشعار فوري (رسالة FCM وصلت والتطبيق مفتوح: Firebase مابيعرضهاش لوحده في الحالة دي)
  static Future<void> showNotification(String title, String body) =>
      _call('showNotification', {'title': title, 'body': body});

  /// مشاركة نص (مش صورة: رسم صورة من الشاشة ممنوع في المشروع). بترجع false لو المشاركة مش متاحة.
  static Future<bool> shareText(String text, {String? subject}) async =>
      await _call<bool>('shareText', {'text': text, 'subject': subject}) ?? false;

  static Future<void> vibrate(int ms) => _call('vibrate', {'ms': ms});

  /// اسم المكان من خدمة العناوين في الموبايل (من غير أي خدمة خارجية)
  static Future<Map<String, String?>?> placeName(double lat, double lng) async {
    final r = await _call<Map>('placeName', {'lat': lat, 'lng': lng});
    return r?.map((k, v) => MapEntry('$k', v as String?));
  }
}

class AdhanStatus {
  final bool exactAlarms;
  final bool battery;
  final bool notifications;
  const AdhanStatus({required this.exactAlarms, required this.battery, required this.notifications});

  bool get allGood => exactAlarms && battery && notifications;
}
