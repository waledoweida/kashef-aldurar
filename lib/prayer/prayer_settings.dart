import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/native.dart';
import '../l10n/strings.dart';
import '../salawat/salawat_store.dart';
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
    if (saved == customAdhanVoice && customVoiceName != null) return saved!;
    if (saved != null && adhanVoiceByKey(saved) != null) return saved;
    return adhanVoices.isEmpty ? systemAdhanVoice : adhanVoices.first.key;
  }

  /// اسم الملف اللي المستخدم رفعه كصوت أذان (null لو مارفعش)
  String? get customVoiceName => prefs.getString('pr_custom_name');

  Future<void> setCustomVoice(String name) async {
    await prefs.setString('pr_custom_name', name);
    await prefs.setString('pr_voice', customAdhanVoice);
    await _changed();
  }

  Future<void> removeCustomVoice() async {
    await prefs.remove('pr_custom_name');
    if (prefs.getString('pr_voice') == customAdhanVoice) await prefs.remove('pr_voice');
    await _changed();
  }

  /// التذكير قبل الأذان بصوت «اقتربت صلاة …» لكل صلاة، أو بصوت الإشعارات العادي
  bool get reminderVoice => prefs.getBool('pr_before_voice') ?? true;

  Future<void> setReminderVoice(bool v) async {
    await prefs.setBool('pr_before_voice', v);
    await _changed();
  }

  /// صوت إشعار الصلاة على النبي: notif (صوت الإشعارات) أو voice («صلّوا على النبي») أو tone (نغمة)
  static const salawatSounds = ['voice', 'tone', 'notif'];
  String get salawatSound {
    final v = prefs.getString('sw_remind_sound') ?? 'voice';
    return salawatSounds.contains(v) ? v : 'voice';
  }

  Future<void> setSalawatSound(String v) async {
    await prefs.setString('sw_remind_sound', v);
    await _changed();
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

  /// تكرار تذكير الصلاة على النبي ﷺ بالساعات: 0 = مرة في اليوم في [salawatAt]،
  /// غير كده كل كام ساعة من 9 الصبح لـ 9 بالليل (مش بالليل عشان مايصحّيش حد).
  int get salawatEvery {
    final v = prefs.getInt('sw_remind_every') ?? 0;
    return salawatEveryChoices.contains(v) ? v : 0;
  }

  static const salawatEveryChoices = [0, 1, 2, 3];
  static const salawatWindowStart = 9, salawatWindowEnd = 21;

  /// أوقات تذكير الصلاة على النبي في اليوم بالدقايق من نص الليل
  List<int> get salawatMinutes {
    final every = salawatEvery;
    if (every == 0) return [salawatAt];
    return [for (var h = salawatWindowStart; h <= salawatWindowEnd; h += every) h * 60];
  }

  Future<void> setSalawatEvery(int hours) async {
    await prefs.setInt('sw_remind_every', hours);
    if (!salawatReminder) await prefs.setBool('sw_remind', true);
    await _changed();
  }

  /// تذكير قبل الأذان وبعده لكل صلاة من الخمس. قبل الأذان «بقي 10 دقائق على أذان الظهر»،
  /// وبعده «هل صليت الظهر؟». مقفولين في الأول، والدقايق بيختارها المستخدم.
  static const beforeChoices = [5, 10, 15, 20, 30];
  static const afterChoices = [10, 15, 20, 30, 45];
  bool get remindBefore => prefs.getBool('pr_before') ?? false;
  int get remindBeforeMin {
    final v = prefs.getInt('pr_before_min') ?? 10;
    return beforeChoices.contains(v) ? v : 10;
  }

  bool get remindAfter => prefs.getBool('pr_after') ?? false;
  int get remindAfterMin {
    final v = prefs.getInt('pr_after_min') ?? 20;
    return afterChoices.contains(v) ? v : 20;
  }

  Future<void> setRemindBefore(bool v, {int? minutes}) async {
    await prefs.setBool('pr_before', v);
    if (minutes != null) await prefs.setInt('pr_before_min', minutes);
    await _changed();
  }

  Future<void> setRemindAfter(bool v, {int? minutes}) async {
    await prefs.setBool('pr_after', v);
    if (minutes != null) await prefs.setInt('pr_after_min', minutes);
    await _changed();
  }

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
    final salawat = salawatReminder ? salawatMinutes : const <int>[];
    for (var i = 0; i < 30; i++) {
      final t = timesFor(DateTime(now.year, now.month, now.day + i));
      final day = DateTime(now.year, now.month, now.day + i);
      days.add({
        for (final p in Prayer.values) p.name: t[p].millisecondsSinceEpoch,
        // تذكيرات الصلاة: المفتاح pre_الصلاة وpost_الصلاة، والوقت جاهز بالملّي ثانية
        if (remindBefore)
          for (final p in mainPrayers)
            'pre_${p.name}': t[p].subtract(Duration(minutes: remindBeforeMin)).millisecondsSinceEpoch,
        if (remindAfter)
          for (final p in mainPrayers)
            'post_${p.name}': t[p].add(Duration(minutes: remindAfterMin)).millisecondsSinceEpoch,
        // الصلاة على النبي: salawat ثم salawat_1 و salawat_2 ... لو التذكير أكتر من مرة في اليوم
        for (var k = 0; k < salawat.length; k++)
          (k == 0 ? 'salawat' : 'salawat_$k'):
              DateTime(day.year, day.month, day.day, salawat[k] ~/ 60, salawat[k] % 60).millisecondsSinceEpoch,
      });
    }
    String prayerName(Prayer p) => S.t('p_${p.name}');
    final mins = S.minutes(remindBeforeMin);
    await KashefNative.setPrayerData(
      days: days,
      names: {for (final p in Prayer.values) p.name: S.t('p_${p.name}')},
      place: placeName,
      alerts: adhanAlerts,
      adhanInSilent: adhanInSilent,
      voice: adhanVoice == customAdhanVoice ? customAdhanVoice : adhanVoiceByKey(adhanVoice)?.raw ?? systemAdhanVoice,
      reminderVoice: reminderVoice,
      salawatSound: salawatSound,
      salawatChannelName: S.t('salawat_notif'),
      pinned: pinnedBar,
      alertTitle: S.t('adhan_title'),
      stopLabel: S.t('adhan_stop'),
      voiceChannelName: S.t('adhan_voice'),
      adhkarMorning: adhkarMorning,
      adhkarEvening: adhkarEvening,
      adhkarSalawat: salawatReminder,
      prayerReminders: remindBefore || remindAfter,
      adhkarTitles: {
        'morning': S.t('adhkar_remind_morning'),
        'evening': S.t('adhkar_remind_evening'),
        'salawat': S.t('salawat_remind_title'),
        for (final p in mainPrayers) ...{
          'pre_${p.name}': S.t('pr_before_title').replaceAll('{m}', mins).replaceAll('{p}', prayerName(p)),
          'post_${p.name}': S.t('pr_after_title').replaceAll('{p}', prayerName(p)),
          // اسم قناة الإشعار في إعدادات أندرويد (كل صلاة ليها صوتها)
          'ch_pre_${p.name}': S.t('pr_before_channel').replaceAll('{p}', prayerName(p)),
        },
      },
      // نص الإشعار تحت العنوان: صيغة الصلاة على النبي ﷺ كاملة زي ما هي في المليونية
      adhkarBodies: {
        'salawat': salawatForms.first.text,
        for (final p in mainPrayers) ...{
          'pre_${p.name}': S.t('pr_before_body'),
          'post_${p.name}': S.t('pr_after_body'),
        },
      },
    );
  }
}
