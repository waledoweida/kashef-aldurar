import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/radio/radio_screen.dart';
import 'package:kashef_aldurar/services/remote_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_test.dart' show pumpApp, openFeature;

Future<void> openRadio(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  await pumpApp(tester, prefs: prefs);
  await openFeature(tester, 'radio');
  await tester.pumpAndSettle();
  expect(find.byType(RadioScreen), findsOneWidget);
}

String twoStations() => jsonEncode(const RemoteSettings(stations: [
      RadioStation('cairo', 'إذاعة القرآن الكريم من القاهرة', 'Quran Radio Cairo', 'https://example.com/cairo'),
      RadioStation('second', 'محطة تانية', 'Second station', 'https://example.com/second'),
    ]).toMap());

void main() {
  testWidgets('شاشة التشغيل بتفتح على طول بالشعار و«بث مباشر» والزرار الكبير', (tester) async {
    await openRadio(tester);
    expect(find.byKey(const ValueKey('radio_player')), findsOneWidget);
    expect(find.byKey(const ValueKey('radio_artwork')), findsOneWidget);
    expect(find.byKey(const ValueKey('radio_live')), findsOneWidget);
    expect(find.byKey(const ValueKey('radio_toggle')), findsOneWidget);
    expect(find.text('إذاعة القرآن الكريم من القاهرة'), findsOneWidget);
    // محطة واحدة: مفيش اختيار محطات
    expect(find.byType(ChoiceChip), findsNothing);
  });

  testWidgets('من غير مشغّل صوت (أو من غير نت) بتظهر رسالة واضحة مش بتقع', (tester) async {
    await openRadio(tester);
    await tester.tap(find.byKey(const ValueKey('radio_toggle')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('لو فيه أكتر من محطة بتختار منهم، والاختيار بيتفتكر', (tester) async {
    await openRadio(tester, prefs: {'remote_settings': twoStations()});
    expect(find.byType(ChoiceChip), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('radio_station_second')));
    await tester.pumpAndSettle();
    expect(find.text('محطة تانية'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('radio_toggle')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('radio_station'), 'second');
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openRadio(tester, prefs: {'remote_settings': twoStations()});
    await tester.tap(find.byKey(const ValueKey('radio_toggle')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('الشعار نفسه زرار: الدوسة عليه بتشغّل زي الزرار الكبير', (tester) async {
    await openRadio(tester);
    await tester.tap(find.byKey(const ValueKey('radio_artwork_tap')));
    await tester.pumpAndSettle();
    // من غير مشغّل صوت في الاختبار: نفس رسالة «مفيش نت» بتظهر، يعني الدوسة وصلت للتشغيل
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('موجات الصوت ساكتة والإذاعة واقفة، ومفيش عدّاد ولا إيقاف تلقائي', (tester) async {
    await openRadio(tester);
    expect(find.byKey(const ValueKey('radio_eq')), findsOneWidget);
    expect(find.byKey(const ValueKey('radio_listening')), findsNothing);
    expect(find.byKey(const ValueKey('radio_sleep')), findsNothing);
  });

  test('الوقت بيتكتب بالدقايق والثواني، وبالساعات لو عدّى ساعة', () {
    expect(formatClock(const Duration(seconds: 7)), '0:07');
    expect(formatClock(const Duration(minutes: 5, seconds: 7)), '5:07');
    expect(formatClock(const Duration(hours: 1, minutes: 2, seconds: 9)), '1:02:09');
  });

  test('أعمدة موجات الصوت دايمًا جوه ارتفاع الصف', () {
    for (var i = 0; i < 13; i++) {
      for (var t = 0.0; t < 1; t += 0.01) {
        final h = barHeight(i, t);
        expect(h, inInclusiveRange(6, 34));
      }
    }
  });

  test('الإيقاف التلقائي بيتظبط وبيتلغي', () {
    final now = DateTime(2026, 12, 12, 4);
    RadioSleepTimer.start(30, now: () => now);
    expect(RadioSleepTimer.endsAt.value, now.add(const Duration(minutes: 30)));
    expect(RadioSleepTimer.minutes, 30);
    RadioSleepTimer.start(15, now: () => now);
    expect(RadioSleepTimer.endsAt.value, now.add(const Duration(minutes: 15)));
    RadioSleepTimer.cancel();
    expect(RadioSleepTimer.endsAt.value, isNull);
    expect(RadioSleepTimer.minutes, isNull);
  });
}
