import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/prayer/adhan_voice.dart';
import 'package:kashef_aldurar/prayer/adhan_voice_screen.dart';
import 'package:kashef_aldurar/prayer/prayer_screen.dart';
import 'package:kashef_aldurar/prayer/prayer_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'home_test.dart' show pumpApp, openFeature;

const _voices = [AdhanVoice('makkah', 'Adhan.webm — Someone — CC BY-SA 3.0', 180)];

/// كود أندرويد الوهمي: اختيار الملف بيرجع [pick]، والمعاينة ثانية واحدة
List<MethodCall> _mockNative({Object? pick}) {
  final calls = <MethodCall>[];
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), (call) async {
    calls.add(call);
    return switch (call.method) {
      'previewAdhan' => 1000,
      'pickAdhanFile' => pick,
      _ => null,
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(const MethodChannel('kashef/native'), null));
  return calls;
}

Map _lastPrayerData(List<MethodCall> calls) => calls.lastWhere((c) => c.method == 'setPrayerData').arguments as Map;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _openVoices(WidgetTester tester) async {
  await pumpApp(tester);
  await openFeature(tester, 'prayer');
  final tile = find.byKey(const ValueKey('adhan_voice_tile'));
  await tester.scrollUntilVisible(tile, 150,
      scrollable: find.descendant(of: find.byType(PrayerScreen), matching: find.byType(Scrollable)).first);
  await tester.pump();
  await tester.tap(tile);
  await _settle(tester);
  expect(find.byType(AdhanVoiceScreen), findsOneWidget);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => adhanVoicesOverride = const []);

  test('صوت المستخدم: بيتحفظ باسمه ويتبعت لأندرويد، ولو اتشال يرجع للافتراضي', () async {
    adhanVoicesOverride = _voices;
    final calls = _mockNative();
    final s = PrayerSettings(await SharedPreferences.getInstance());
    // «custom» من غير ملف محفوظ مايتقبلش
    await s.setAdhanVoice(customAdhanVoice);
    expect(s.adhanVoice, 'makkah');

    await s.setCustomVoice('أذان الشيخ');
    expect(s.customVoiceName, 'أذان الشيخ');
    expect(s.adhanVoice, customAdhanVoice);
    expect(_lastPrayerData(calls)['voice'], customAdhanVoice);

    await s.removeCustomVoice();
    expect(s.customVoiceName, isNull);
    expect(s.adhanVoice, 'makkah');
  });

  test('صوت «اقتربت صلاة …» وصوت إشعار الصلاة على النبي بيتبعتوا لأندرويد', () async {
    final calls = _mockNative();
    final s = PrayerSettings(await SharedPreferences.getInstance());
    expect(s.reminderVoice, isTrue);
    expect(s.salawatSound, 'voice');
    await s.setRemindBefore(true);
    var args = _lastPrayerData(calls);
    expect(args['reminderVoice'], isTrue);
    expect(args['salawatSound'], 'voice');
    expect(args['salawatChannelName'], 'إشعار الصلاة على النبي ﷺ');
    expect((args['adhkarTitles'] as Map)['ch_pre_maghrib'], 'تذكير صلاة المغرب');

    await s.setReminderVoice(false);
    await s.setSalawatSound('tone');
    args = _lastPrayerData(calls);
    expect(args['reminderVoice'], isFalse);
    expect(args['salawatSound'], 'tone');
  });

  testWidgets('اختيار صوت من الجهاز: يظهر باسمه ويبقى هو المختار، والحذف يشيله', (tester) async {
    adhanVoicesOverride = _voices;
    final calls = _mockNative(pick: {'name': 'أذاني', 'ms': 90000});
    await _openVoices(tester);
    expect(find.byKey(const ValueKey('voice_custom')), findsNothing);

    await _tap(tester, find.byKey(const ValueKey('voice_pick')));
    expect(calls.where((c) => c.method == 'pickAdhanFile'), hasLength(1));
    expect(find.text('صار صوتك هو صوت الأذان'), findsOneWidget);
    final custom = find.byKey(const ValueKey('voice_custom'));
    expect(custom, findsOneWidget);
    expect(find.descendant(of: custom, matching: find.text('أذاني')), findsOneWidget);
    expect(find.descendant(of: custom, matching: find.byIcon(Icons.radio_button_checked_rounded)), findsOneWidget);
    expect(find.text('استبدل الصوت'), findsOneWidget);

    await _tap(tester, find.byKey(const ValueKey('voice_play_custom')));
    expect(calls.lastWhere((c) => c.method == 'previewAdhan').arguments, {'raw': customAdhanVoice});

    await _tap(tester, find.byKey(const ValueKey('voice_custom_remove')));
    expect(calls.where((c) => c.method == 'deleteCustomAdhan'), hasLength(1));
    expect(find.byKey(const ValueKey('voice_custom')), findsNothing);
    expect(find.text('اختر صوتًا من جهازك'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('ملف كبير: رسالة ومفيش حاجة بتتغير', (tester) async {
    _mockNative(pick: {'error': 'too_big'});
    await _openVoices(tester);
    await _tap(tester, find.byKey(const ValueKey('voice_pick')));
    expect(find.text('الملف أكبر من 20 ميجابايت'), findsOneWidget);
    expect(find.byKey(const ValueKey('voice_custom')), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('شاشة المواقيت: صوت «اقتربت صلاة …» وصوت إشعار الصلاة على النبي', (tester) async {
    final calls = _mockNative();
    await pumpApp(tester);
    await openFeature(tester, 'prayer');
    final scroll = find.descendant(of: find.byType(PrayerScreen), matching: find.byType(Scrollable)).first;
    final before = find.byKey(const ValueKey('pr_before'));
    await tester.scrollUntilVisible(before, 150, scrollable: scroll);
    await tester.pump();
    expect(find.byKey(const ValueKey('pr_before_voice')), findsNothing);
    await _tap(tester, before);
    final voice = find.byKey(const ValueKey('pr_before_voice'));
    expect(voice, findsOneWidget);
    await _tap(tester, voice);
    expect(_lastPrayerData(calls)['reminderVoice'], isFalse);

    await _tap(tester, find.byKey(const ValueKey('salawat_remind')));
    expect(find.byKey(const ValueKey('sw_sound_play_salawat_short')), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('sw_sound_tone')));
    expect(_lastPrayerData(calls)['salawatSound'], 'tone');
    expect(find.byKey(const ValueKey('sw_sound_play_salawat_tone')), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('sw_sound_notif')));
    expect(find.byKey(const ValueKey('sw_sound_play_salawat_tone')), findsNothing);
  });
}
