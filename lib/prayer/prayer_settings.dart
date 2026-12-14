import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/native.dart';
import '../l10n/strings.dart';
import 'adhan_voice.dart';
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

  /// الأذان والموبايل صامت أو على الهزاز: مقفول في الأول عشان مايرنّش في المسجد أو في اجتماع.
  /// لو اتفعّل بيأذّن بصوت المنبّه حتى في الصامت.
  bool get adhanInSilent => prefs.getBool('pr_silent') ?? false;

  /// صوت الأذان: مفتاح من [adhanVoices] أو [systemAdhanVoice]. لو الصوت المحفوظ مش
  /// موجود في النسخة دي (اتشال أو البناء ماقدرش ينزّله) بنرجع لأول صوت متاح.
  String get adhanVoice {
    final saved = prefs.getString('pr_voice');
    if (saved == systemAdhanVoice) return saved!;
    if (saved != null && adhanVoiceByKey(saved) != null) return saved;
    return adhanVoices.isEmpty ? systemAdhanVoice : adhanVoices.first.key;
  }

  /// تذكير أذكار الصباح (بعد الفجر بنص ساعة) والمساء (بعد العصر بربع ساعة).
  /// معمولين في نفس منبّه المواقيت بـ Kotlin عشان يشتغلوا والتطبيق مقفول.
  bool get adhkarMorning => prefs.getBool('adhkar_alert_morning') ?? false;
  bool get adhkarEvening => prefs.getBool('adhkar_alert_evening') ?? false;
  bool adhkarAlert(String kind) => kind == 'morning' ? adhkarMorning : adhkarEvening;

  /// تذكير الصلاة على النبي ﷺ: مرة كل يوم في الوقت اللي المستخدم يختاره (دقايق من نص الليل).
  /// بيتعمل في نفس منبّه المواقيت عشان يشتغل والتطبيق مقفول.
  bool get salawatReminder => prefs.getBool('sw_remind') ?? false;
  int get salawatAt => prefs.getInt('sw_remind_at') ?? 21 * 60;

  Future<void> setSalawatReminder(bool v) async {
    await prefs.setBool('sw_remind', v);
    await _changed();
  }

  Future<void> setSalawatAt(int minutes) async {
    await prefs.setInt('sw_remind_at', minutes % (24 * 60));
    await _changed();
  }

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

  Future<void> setAdhanInSilent(bool v) async {
    await prefs.setBool('pr_silent', v);
    await _changed();
  }

  Future<void> setAdhanVoice(String key) async {
    await prefs.setString('pr_voice', key);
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

  /// بيبعت مواقيت 30 يوم لكود أندرويد: المنبهات والإشعار الثابت والويدجت بيشتغلوا
  /// منها والتطبيق مقفول، فمحتاجين يكون عندهم أيام قدام مش النهارده بس.
  /// كانت 7 أيام، فلو المستخدم مافتحش التطبيق أسبوع الأذان كان بيقف.
  Future<void> syncNative() async {
    final now = DateTime.now();
    final days = <Map<String, dynamic>>[];
    for (var i = 0; i < 30; i++) {
      final t = timesFor(DateTime(now.year, now.month, now.day + i));
      final day = DateTime(now.year, now.month, now.day + i);
      days.add({
        for (final p in Prayer.values) p.name: t[p].millisecondsSinceEpoch,
        if (salawatReminder)
          'salawat': DateTime(day.year, day.month, day.day, salawatAt ~/ 60, salawatAt % 60).millisecondsSinceEpoch,
      });
    }
    await KashefNative.setPrayerData(
      days: days,
      names: {for (final p in Prayer.values) p.name: S.t('p_${p.name}')},
      place: placeName,
      alerts: adhanAlerts,
      adhanInSilent: adhanInSilent,
      voice: adhanVoiceByKey(adhanVoice)?.raw ?? systemAdhanVoice,
      pinned: pinnedBar,
      alertTitle: S.t('adhan_title'),
      stopLabel: S.t('adhan_stop'),
      voiceChannelName: S.t('adhan_voice'),
      adhkarMorning: adhkarMorning,
      adhkarEvening: adhkarEvening,
      adhkarSalawat: salawatReminder,
      adhkarTitles: {
        'morning': S.t('adhkar_remind_morning'),
        'evening': S.t('adhkar_remind_evening'),
        'salawat': S.t('salawat_remind_title'),
      },
    );
  }
}
