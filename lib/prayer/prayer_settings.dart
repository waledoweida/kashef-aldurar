import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/native.dart';
import '../l10n/strings.dart';
import 'cities.dart';
import 'prayer_times.dart';

/// إعدادات المواقيت والمكان. القاهرة هي البداية عشان الشاشة يبقى فيها مواقيت
/// من أول فتحة حتى قبل ما المستخدم يدّي إذن الموقع.
class PrayerSettings extends ChangeNotifier {
  final SharedPreferences prefs;
  PrayerSettings(this.prefs);

  double get lat => prefs.getDouble('pr_lat') ?? 30.0444;
  double get lng => prefs.getDouble('pr_lng') ?? 31.2357;
  String get placeName => prefs.getString('pr_place') ?? 'القاهرة';
  String get methodId => prefs.getString('pr_method') ?? 'egypt';
  bool get hanafiAsr => prefs.getBool('pr_hanafi') ?? false;
  bool get adhanAlerts => prefs.getBool('pr_alerts') ?? false;
  bool get pinnedBar => prefs.getBool('pr_pinned') ?? false;

  /// تذكير أذكار الصباح (بعد الفجر بنص ساعة) والمساء (بعد العصر بربع ساعة).
  /// معمولين في نفس منبّه المواقيت بـ Kotlin عشان يشتغلوا والتطبيق مقفول.
  bool get adhkarMorning => prefs.getBool('adhkar_alert_morning') ?? false;
  bool get adhkarEvening => prefs.getBool('adhkar_alert_evening') ?? false;
  bool adhkarAlert(String kind) => kind == 'morning' ? adhkarMorning : adhkarEvening;

  DayPrayerTimes timesFor(DateTime date) => calculatePrayerTimes(
        date: date,
        lat: lat,
        lng: lng,
        method: methodById(methodId),
        hanafiAsr: hanafiAsr,
      );

  NextPrayer next(DateTime now) =>
      nextPrayerFrom(timesFor(now), timesFor(DateTime(now.year, now.month, now.day + 1)), now);

  Future<void> setCity(City c) async {
    await prefs.setDouble('pr_lat', c.lat);
    await prefs.setDouble('pr_lng', c.lng);
    await prefs.setString('pr_place', c.name);
    await prefs.setString('pr_method', c.method);
    await _changed();
  }

  Future<void> setPosition(double lat, double lng, String name, {String? method}) async {
    await prefs.setDouble('pr_lat', lat);
    await prefs.setDouble('pr_lng', lng);
    await prefs.setString('pr_place', name);
    if (method != null) await prefs.setString('pr_method', method);
    await _changed();
  }

  Future<void> setMethod(String id) async {
    await prefs.setString('pr_method', id);
    await _changed();
  }

  Future<void> setHanafi(bool v) async {
    await prefs.setBool('pr_hanafi', v);
    await _changed();
  }

  Future<void> setAdhanAlerts(bool v) async {
    await prefs.setBool('pr_alerts', v);
    await _changed();
  }

  Future<void> setPinnedBar(bool v) async {
    await prefs.setBool('pr_pinned', v);
    await _changed();
  }

  Future<void> setAdhkarAlert(String kind, bool v) async {
    await prefs.setBool('adhkar_alert_$kind', v);
    await _changed();
  }

  Future<void> _changed() async {
    notifyListeners();
    await syncNative();
  }

  /// بيبعت مواقيت 7 أيام لكود أندرويد: المنبهات والإشعار الثابت والويدجت بيشتغلوا
  /// منها والتطبيق مقفول، فمحتاجين يكون عندهم أيام قدام مش النهارده بس.
  Future<void> syncNative() async {
    final now = DateTime.now();
    final days = <Map<String, dynamic>>[];
    for (var i = 0; i < 7; i++) {
      final t = timesFor(DateTime(now.year, now.month, now.day + i));
      days.add({
        for (final p in Prayer.values) p.name: t[p].millisecondsSinceEpoch,
      });
    }
    await KashefNative.setPrayerData(
      days: days,
      names: {for (final p in Prayer.values) p.name: S.t('p_${p.name}')},
      place: placeName,
      alerts: adhanAlerts,
      pinned: pinnedBar,
      alertTitle: S.t('adhan_title'),
      adhkarMorning: adhkarMorning,
      adhkarEvening: adhkarEvening,
      adhkarTitles: {'morning': S.t('adhkar_remind_morning'), 'evening': S.t('adhkar_remind_evening')},
    );
  }
}
