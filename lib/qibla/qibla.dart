import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// مكان الكعبة المشرفة
const kaabaLat = 21.422487;
const kaabaLng = 39.826206;

double _rad(double d) => d * math.pi / 180;
double _deg(double r) => r * 180 / math.pi;

/// اتجاه القبلة بالدرجات من الشمال الحقيقي (مع عقارب الساعة)، على أقصر طريق على الكرة الأرضية
double qiblaBearing(double lat, double lng) {
  final p1 = _rad(lat), p2 = _rad(kaabaLat), dl = _rad(kaabaLng - lng);
  final y = math.sin(dl) * math.cos(p2);
  final x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl);
  return (_deg(math.atan2(y, x)) + 360) % 360;
}

/// المسافة للكعبة بالكيلومتر
double distanceToKaabaKm(double lat, double lng) {
  const r = 6371.0;
  final dp = _rad(kaabaLat - lat), dl = _rad(kaabaLng - lng);
  final a =
      math.pow(math.sin(dp / 2), 2) + math.cos(_rad(lat)) * math.cos(_rad(kaabaLat)) * math.pow(math.sin(dl / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// أقصر لفّة من اتجاه لاتجاه: موجب يعني لف يمين (مع عقارب الساعة)، من -180 لـ 180
double turnBy(double from, double to) => ((to - from) % 360 + 540) % 360 - 180;

/// واحد من 8 اتجاهات (0 شمال، 1 شمال شرق، ... 7 شمال غرب)
int compassPoint(double bearing) => ((bearing % 360) / 45).round() % 8;

/// قراية البوصلة: الاتجاه من الشمال الحقيقي، ودقّة الحساس (0 مش موثوق، 1 ضعيف، 2 متوسط، 3 عالي)
class CompassReading {
  /// الاتجاه اللي قدّامك من الشمال الحقيقي: راس الموبايل لو نايم، وضهره لو واقف قدام وشّك
  final double heading;
  final int accuracy;

  /// الموبايل واقف قدامك (زي ما بتصوّر) مش نايم على كفّك
  final bool upright;
  const CompassReading(this.heading, this.accuracy, {this.upright = false});

  /// من مصفوفة الدوران اللي بيبعتها أندرويد (SensorManager.getRotationMatrix، 9 أرقام)
  /// والانحراف المغناطيسي للمكان
  factory CompassReading.fromRotation(List<double> r, double declination, int accuracy) =>
      CompassReading((forwardHeading(r) + declination + 720) % 360, accuracy, upright: r[8] < 0.5);
}

/// الاتجاه اللي «قدّامك» من الشمال المغناطيسي، سواء الموبايل نايم على كفّك أو واقف قدام وشّك.
///
/// r بتحوّل من محاور الموبايل لمحاور الأرض (X شرق، Y شمال، Z فوق): العمود 1 هو راس الموبايل والعمود 2
/// هو الشاشة، وr[8] قد إيه الشاشة باصّة لفوق (1 نايم، 0 واقف). لما الموبايل نايم راسه هي اللي بتشاور
/// قدّام، ولما يقف ضهره (عكس الشاشة) هو اللي بيشاور قدّام. بناخد الاتنين على الأرض، الراس بوزن f²
/// والضهر بوزن 1 - f²: وأنت بترفع الموبايل الاتنين بيشاوروا لنفس الناحية فمفيش قفزة، ووهو واقف
/// ميلة الإيد يمين أو شمال ماتغيّرش الاتجاه. (getOrientation العادية بتلخبط أول ما الموبايل يقف.)
double forwardHeading(List<double> r) {
  final f = math.pow(r[8].clamp(0.0, 1.0), 2).toDouble();
  final east = f * r[1] - (1 - f) * r[2];
  final north = f * r[4] - (1 - f) * r[5];
  return (math.atan2(east, north) * 180 / math.pi + 360) % 360;
}

/// البوصلة من كود أندرويد (tool/android_kotlin/Compass.kt). الكود هناك بيصحّح الانحراف المغناطيسي
/// للمكان ده، فالاتجاه اللي بيوصل هو من الشمال الحقيقي زي اتجاه القبلة بالظبط.
/// لو الموبايل مفيهوش حساس، الـ stream بيرمي خطأ والشاشة بتعرض الاتجاه بالدرجات.
class Compass {
  static const _ch = EventChannel('kashef/compass');

  /// بتتغيّر في الاختبارات بس
  static Stream<CompassReading> Function(double lat, double lng) stream = _native;

  static Stream<CompassReading> _native(double lat, double lng) {
    if (kIsWeb) return Stream.error('no_sensor');
    return _ch.receiveBroadcastStream({'lat': lat, 'lng': lng}).map((e) {
      final m = e as Map;
      final r = (m['r'] as List).map((v) => (v as num).toDouble()).toList();
      final accuracy = (m['accuracy'] as num?)?.toInt() ?? 3;
      return CompassReading.fromRotation(r, (m['declination'] as num?)?.toDouble() ?? 0, accuracy);
    });
  }
}
