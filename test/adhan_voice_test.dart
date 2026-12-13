import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/prayer/adhan_voice.dart';
import 'package:kashef_aldurar/prayer/adhan_voice_screen.dart';
import 'package:kashef_aldurar/prayer/prayer_screen.dart';
import 'package:kashef_aldurar/prayer/prayer_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_test.dart' show pumpApp, openFeature;

const _voices = [
  AdhanVoice('makkah', 'Adhan, Great Mosque of Mecca - Jan 21, 2013.webm — Someone — CC BY-SA 3.0', 180),
  AdhanVoice('calm', 'Beautiful adhan.ogg — Someone else — CC BY 4.0', 150),
];

/// بيسجّل كل نداء لكود أندرويد، ومعاينة الصوت بترجع ثانية واحدة
List<MethodCall> _mockNative() {
  final calls = <MethodCall>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), (call) async {
    calls.add(call);
    return call.method == 'previewAdhan' ? 1000 : null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), null));
  return calls;
}

Future<void> _openVoices(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  await pumpApp(tester, prefs: prefs);
  await openFeature(tester, 'prayer');
  final tile = find.byKey(const ValueKey('adhan_voice_tile'));
  await tester.scrollUntilVisible(tile, 150,
      scrollable: find.descendant(of: find.byType(PrayerScreen), matching: find.byType(Scrollable)).first);
  await tester.pump();
  await tester.tap(tile);
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(find.byType(AdhanVoiceScreen), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => adhanVoicesOverride = const []);

  Future<PrayerSettings> settings(Map<String, Object> prefs) async {
    SharedPreferences.setMockInitialValues(prefs);
    return PrayerSettings(await SharedPreferences.getInstance());
  }

  test('من غير أصوات في النسخة: صوت الإشعارات العادي', () async {
    expect((await settings({})).adhanVoice, systemAdhanVoice);
    expect((await settings({'pr_voice': 'makkah'})).adhanVoice, systemAdhanVoice);
  });

  test('أول صوت متاح هو الافتراضي، والصوت المحفوظ لو اتشال بيرجع للأول', () async {
    adhanVoicesOverride = _voices;
    expect((await settings({})).adhanVoice, 'makkah');
    expect((await settings({'pr_voice': 'calm'})).adhanVoice, 'calm');
    expect((await settings({'pr_voice': 'gone'})).adhanVoice, 'makkah');
    expect((await settings({'pr_voice': systemAdhanVoice})).adhanVoice, systemAdhanVoice);
    expect(_voices.first.raw, 'adhan_makkah');
  });

  test('الصوت المختار بيوصل لكود أندرويد باسم ملفه', () async {
    adhanVoicesOverride = _voices;
    final calls = _mockNative();
    final s = await settings({});
    await s.setAdhanVoice('calm');
    expect(calls.last.method, 'setPrayerData');
    expect((calls.last.arguments as Map)['voice'], 'adhan_calm');
    await s.setAdhanVoice(systemAdhanVoice);
    expect((calls.last.arguments as Map)['voice'], systemAdhanVoice);
  });

  testWidgets('شاشة الصوت: اختيار ومعاينة ومصادر التسجيلات', (tester) async {
    adhanVoicesOverride = _voices;
    final calls = _mockNative();
    await _openVoices(tester);
    for (final k in ['makkah', 'calm', systemAdhanVoice]) {
      expect(find.byKey(ValueKey('voice_$k')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('voice_play_system')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('voice_calm')));
    await tester.pump();
    final s = PrayerSettings(await SharedPreferences.getInstance());
    expect(s.adhanVoice, 'calm');

    await tester.tap(find.byKey(const ValueKey('voice_play_calm')));
    await tester.pump();
    expect(calls.where((c) => c.method == 'previewAdhan').single.arguments, {'raw': 'adhan_calm'});
    expect(
        find.descendant(of: find.byKey(const ValueKey('voice_play_calm')), matching: find.byIcon(Icons.stop_rounded)),
        findsOneWidget);
    // بعد ما التسجيل يخلص الزرار بيرجع «اسمع»
    await tester.pump(const Duration(milliseconds: 1100));
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('voice_play_calm')), matching: find.byIcon(Icons.play_arrow_rounded)),
        findsOneWidget);

    final credit = find.byKey(const ValueKey('voice_credit_makkah'));
    await tester.scrollUntilVisible(credit, 150,
        scrollable: find.descendant(of: find.byType(AdhanVoiceScreen), matching: find.byType(Scrollable)).first);
    expect(find.textContaining('CC BY-SA 3.0'), findsOneWidget);
  });

  testWidgets('النسخة اللي من غير أصوات: صوت الإشعارات بس ورسالة توضّح', (tester) async {
    _mockNative();
    await _openVoices(tester);
    expect(find.byKey(const ValueKey('voice_system')), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_makkah')), findsNothing);
    expect(find.byKey(const ValueKey('voice_credit_makkah')), findsNothing);
    expect(find.textContaining('لا يتضمن أصواتًا'), findsOneWidget);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2 على 360 عرض', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    adhanVoicesOverride = _voices;
    _mockNative();
    await _openVoices(tester, prefs: {'lang': 'en'});
    expect(find.text('Calm adhan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
