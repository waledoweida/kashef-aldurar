import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'analytics.dart';

/// بيعدّ الأعطال كعدّادات مجهولة في نفس مستند الاستخدام اليومي (مجموعة err).
/// بنسجّل نوع الخطأ + أول ملف من كود التطبيق نفسه بس، ومش بنسجّل رسالة الخطأ،
/// لأن الرسالة ممكن يبقى فيها كلام كتبه المستخدم أو مسار ملف فيه اسمه.
/// تفاصيل الأعطال الكاملة بنتابعها من Google Play Console (Android vitals).
class CrashReporter {
  static void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      Analytics.error(keyFor(details.exception, details.stack));
      previous?.call(details);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      Analytics.error(keyFor(error, stack));
      return true; // اتسجّل؛ مانقفلش التطبيق عشان خطأ اتعامل معاه
    };
  }

  /// مثال: StateError_home_screen_42
  static String keyFor(Object error, StackTrace? stack) {
    final type = error.runtimeType.toString();
    final frame = _firstAppFrame(stack);
    return Analytics.clean(frame == null ? type : '${type}_$frame');
  }

  static String? _firstAppFrame(StackTrace? stack) {
    if (stack == null) return null;
    final m = RegExp(r'package:kashef_aldurar/(?:.*/)?(\w+)\.dart:(\d+)').firstMatch(stack.toString());
    return m == null ? null : '${m.group(1)}_${m.group(2)}';
  }
}
