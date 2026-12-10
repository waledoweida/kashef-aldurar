import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../l10n/strings.dart';
import '../services/native.dart';
import 'cities.dart';
import 'prayer_settings.dart';

/// تحديد المكان بالـ GPS. يرجّع رسالة للمستخدم لو فشل، أو null لو نجح.
/// قائمة المدن موجودة دايمًا كبديل، عشان المواقيت ماتقفش لو الإذن اترفض.
Future<String?> detectLocation(PrayerSettings s) async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return S.t('loc_gps_off');
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      return S.t('loc_denied');
    }
    Position? pos;
    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 20)),
      );
    } catch (_) {
      // جوه البيوت الـ GPS ممكن يتأخر؛ آخر مكان معروف كفاية للمواقيت
      pos = await Geolocator.getLastKnownPosition();
    }
    if (pos == null) return S.t('loc_failed');

    final (city, km) = nearestCity(pos.latitude, pos.longitude);
    final place = await KashefNative.placeName(pos.latitude, pos.longitude)
        .timeout(const Duration(seconds: 10), onTimeout: () => null);
    final name = place?['locality'] ?? place?['admin'] ?? (km < 40 ? city.name : S.t('loc_current'));
    await s.setPosition(pos.latitude, pos.longitude, name ?? city.name,
        method: methodForCountry(place?['country']) ?? (km < 400 ? city.method : null));
    return null;
  } catch (_) {
    return S.t('loc_failed');
  }
}

/// أقرب مدينة معروفة (للاسم وطريقة الحساب لو خدمة العناوين ماردّتش). درجة ≈ 111 كم.
(City, double) nearestCity(double lat, double lng) {
  var best = cities.first;
  var bestD = double.infinity;
  for (final c in cities) {
    final dLat = c.lat - lat;
    final dLng = (c.lng - lng) * 0.9;
    final d = dLat * dLat + dLng * dLng;
    if (d < bestD) {
      bestD = d;
      best = c;
    }
  }
  return (best, math.sqrt(bestD) * 111);
}


/// طريقة الحساب المعتمدة رسميًا في كل دولة
String? methodForCountry(String? iso) => switch ((iso ?? '').toUpperCase()) {
      'EG' || 'SD' || 'LY' || 'SY' || 'LB' => 'egypt',
      'SA' || 'YE' || 'BH' || 'QA' => 'makkah',
      'AE' => 'dubai',
      'KW' => 'kuwait',
      'PK' || 'IN' || 'BD' || 'AF' => 'karachi',
      'US' || 'CA' => 'isna',
      '' => null,
      _ => 'mwl',
    };
