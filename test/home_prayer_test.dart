import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/home/prayer_home_card.dart';
import 'package:kashef_aldurar/prayer/prayer_screen.dart';

import 'home_test.dart' show pumpApp;

/// الرئيسية في وقت معيّن من يوم الجمعة 11 ديسمبر 2026 (المكان الافتراضي القاهرة)
Future<void> homeAt(WidgetTester tester, int hour, [int minute = 0]) async {
  homeClock = () => DateTime(2026, 12, 11, hour, minute);
  addTearDown(() => homeClock = DateTime.now);
  await pumpApp(tester);
}

void main() {
  test('المتبقي بالدقايق، وبالساعات لو أكتر من ساعة', () {
    expect(remainingText(const Duration(minutes: 9)), '9 دقائق');
    expect(remainingText(const Duration(minutes: 8, seconds: 10)), '9 دقائق');
    expect(remainingText(const Duration(minutes: 1)), 'دقيقة واحدة');
    expect(remainingText(const Duration(minutes: 2)), 'دقيقتان');
    expect(remainingText(const Duration(minutes: 5)), '5 دقائق');
    expect(remainingText(const Duration(minutes: 45)), '45 دقيقة');
    expect(remainingText(const Duration(hours: 2)), 'ساعتان');
    expect(remainingText(const Duration(hours: 5, minutes: 9)), '5 ساعات و9 دقائق');
    expect(remainingText(const Duration(hours: 1, minutes: 1)), 'ساعة ودقيقة');
    expect(remainingText(const Duration(hours: 11, minutes: 30)), '11 ساعة و30 دقيقة');
    expect(shortTime(DateTime(2026, 1, 1, 16, 58)), '4:58');
    expect(shortTime(DateTime(2026, 1, 1, 0, 5)), '12:05');
  });

  testWidgets('الصبح: الصلاة القادمة الجمعة، و«ابدأ أذكار الصباح» تحت المواقيت', (tester) async {
    await homeAt(tester, 9);
    expect(find.byKey(const ValueKey('home_prayer_card')), findsOneWidget);
    final next = tester.widget<Text>(find.byKey(const ValueKey('home_next_name')));
    expect(next.data, 'الجمعة');
    expect(find.byKey(const ValueKey('home_adhkar_morning')), findsOneWidget);
    expect(find.byKey(const ValueKey('home_adhkar_evening')), findsNothing);
    // المواقيت الست كلها ظاهرة
    for (final p in ['fajr', 'sunrise', 'dhuhr', 'asr', 'maghrib', 'isha']) {
      expect(find.byKey(ValueKey('home_stop_$p')), findsOneWidget);
    }
  });

  testWidgets('بعد العصر: «ابدأ أذكار المساء»، والزرار بيفتح الأذكار', (tester) async {
    await homeAt(tester, 16);
    expect(find.byKey(const ValueKey('home_adhkar_evening')), findsOneWidget);
    expect(find.byKey(const ValueKey('home_adhkar_morning')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('home_adhkar_start')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('home_prayer_card')), findsNothing);
  });

  testWidgets('بالليل بعد العشاء مفيش جملة أذكار، والصلاة القادمة الفجر', (tester) async {
    await homeAt(tester, 22);
    expect(find.byKey(const ValueKey('home_adhkar_morning')), findsNothing);
    expect(find.byKey(const ValueKey('home_adhkar_evening')), findsNothing);
    expect(tester.widget<Text>(find.byKey(const ValueKey('home_next_name'))).data, 'الفجر');
  });

  testWidgets('الدوس على الكارت بيفتح مواقيت الصلاة', (tester) async {
    await homeAt(tester, 22);
    await tester.tap(find.byKey(const ValueKey('home_next_name')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(PrayerScreen), findsOneWidget);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2 على 360 عرض', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await homeAt(tester, 16);
    expect(tester.takeException(), isNull);
  });
}
