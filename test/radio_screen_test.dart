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
}
