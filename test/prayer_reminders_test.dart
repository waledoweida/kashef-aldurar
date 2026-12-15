import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/prayer/prayer_screen.dart';
import 'package:kashef_aldurar/prayer/prayer_settings.dart';
import 'package:kashef_aldurar/prayer/prayer_times.dart';
import 'package:kashef_aldurar/salawat/salawat_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_test.dart' show pumpApp, openFeature;

List<MethodCall> _mockNative() {
  final calls = <MethodCall>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), (call) async {
    calls.add(call);
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), null));
  return calls;
}

Map _lastPrayerData(List<MethodCall> calls) => calls.lastWhere((c) => c.method == 'setPrayerData').arguments as Map;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('الدقائق بالفصحى', () {
    expect(S.minutes(1), 'دقيقة واحدة');
    expect(S.minutes(5), '5 دقائق');
    expect(S.minutes(10), '10 دقائق');
    expect(S.minutes(15), '15 دقيقة');
  });

  test('تذكير قبل الأذان وبعده: وقت لكل صلاة من الخمس ونص الإشعار', () async {
    final calls = _mockNative();
    final prayer = PrayerSettings(await SharedPreferences.getInstance());
    await prayer.setHanafi(false);
    var args = _lastPrayerData(calls);
    expect(args['prayerReminders'], isFalse);
    expect((args['days'] as List).first.keys.where((k) => '$k'.startsWith('pre_')), isEmpty);

    await prayer.setRemindBefore(true, minutes: 15);
    await prayer.setRemindAfter(true);
    args = _lastPrayerData(calls);
    expect(args['prayerReminders'], isTrue);
    final days = (args['days'] as List).cast<Map>();
    for (final day in days.take(3)) {
      for (final p in mainPrayers) {
        expect(day['pre_${p.name}'], (day[p.name] as int) - 15 * 60000);
        expect(day['post_${p.name}'], (day[p.name] as int) + 20 * 60000);
      }
      expect(day.containsKey('pre_sunrise'), isFalse);
    }
    final titles = args['adhkarTitles'] as Map;
    expect(titles['pre_dhuhr'], 'بقي 15 دقيقة على أذان الظهر');
    expect(titles['post_fajr'], 'هل صلّيت الفجر؟');
    expect((args['adhkarBodies'] as Map)['pre_asr'], 'تهيّأ للصلاة');

    await prayer.setRemindBefore(false);
    args = _lastPrayerData(calls);
    expect(args['prayerReminders'], isTrue); // اللي بعد الصلاة لسه شغال
    expect((args['days'] as List).first.containsKey('pre_fajr'), isFalse);
    expect(prayer.remindBeforeMin, 15); // الاختيار محفوظ لو رجع شغّله
  });

  test('إشعار الصلاة على النبي: مرة في اليوم أو كل كام ساعة من 9 الصبح لـ 9 بالليل، وبالصيغة الكاملة', () async {
    final calls = _mockNative();
    final prayer = PrayerSettings(await SharedPreferences.getInstance());
    await prayer.setSalawatEvery(3); // بيشغّل التذكير كمان
    expect(prayer.salawatReminder, isTrue);
    expect(prayer.salawatMinutes, [9 * 60, 12 * 60, 15 * 60, 18 * 60, 21 * 60]);
    var args = _lastPrayerData(calls);
    final day = (args['days'] as List).first as Map;
    final hours = [
      for (final k in ['salawat', 'salawat_1', 'salawat_2', 'salawat_3', 'salawat_4'])
        DateTime.fromMillisecondsSinceEpoch(day[k] as int).hour,
    ];
    expect(hours, [9, 12, 15, 18, 21]);
    expect(day.containsKey('salawat_5'), isFalse);
    expect((args['adhkarBodies'] as Map)['salawat'], 'اللَّهُمَّ صَلِّ وَسَلِّمْ وَبَارِكْ عَلَى سَيِّدِنَا مُحَمَّدٍ');
    expect((args['adhkarBodies'] as Map)['salawat'], salawatForms.first.text);

    await prayer.setSalawatEvery(1);
    expect(prayer.salawatMinutes, hasLength(13));

    await prayer.setSalawatEvery(0);
    await prayer.setSalawatAt(20 * 60 + 30);
    args = _lastPrayerData(calls);
    final once = (args['days'] as List).first as Map;
    expect(once.containsKey('salawat_1'), isFalse);
    final at = DateTime.fromMillisecondsSinceEpoch(once['salawat'] as int);
    expect((at.hour, at.minute), (20, 30));
  });

  testWidgets('شاشة المواقيت: تذكيرات الصلاة والصلاة على النبي', (tester) async {
    final calls = _mockNative();
    await pumpApp(tester);
    await openFeature(tester, 'prayer');
    final scroll = find.descendant(of: find.byType(PrayerScreen), matching: find.byType(Scrollable)).first;

    final before = find.byKey(const ValueKey('pr_before'));
    await tester.scrollUntilVisible(before, 150, scrollable: scroll);
    await tester.pump();
    expect(find.text('قبل كل أذان بـ 10 دقائق'), findsOneWidget);
    await tester.tap(before);
    await tester.pumpAndSettle();
    final chip = find.byKey(const ValueKey('pr_before_5'));
    await tester.ensureVisible(chip);
    await tester.pump();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('قبل كل أذان بـ 5 دقائق'), findsOneWidget);
    expect(_lastPrayerData(calls)['prayerReminders'], isTrue);

    final after = find.byKey(const ValueKey('pr_after'));
    await tester.ensureVisible(after);
    await tester.pump();
    await tester.tap(after);
    await tester.pumpAndSettle();
    expect(find.text('بعد كل أذان بـ 20 دقيقة'), findsOneWidget);

    final sw = find.byKey(const ValueKey('salawat_remind'));
    await tester.ensureVisible(sw);
    await tester.pump();
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('salawat_remind_time')), findsOneWidget);
    final every = find.byKey(const ValueKey('sw_every_2'));
    await tester.ensureVisible(every);
    await tester.pump();
    await tester.tap(every);
    await tester.pumpAndSettle();
    expect(find.text('كل ساعتين من 9 صباحًا إلى 9 مساءً'), findsOneWidget);
    expect(find.byKey(const ValueKey('salawat_remind_time')), findsNothing);
    expect((_lastPrayerData(calls)['days'] as List).first.containsKey('salawat_6'), isTrue);
  });
}
