import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/mushaf_screen.dart';
import 'package:kashef_aldurar/quran/quran_audio_screen.dart';
import 'package:kashef_aldurar/quran/quran_screen.dart';
import 'package:kashef_aldurar/quran/recitation.dart';
import 'package:kashef_aldurar/quran/recitation_downloads.dart';
import 'package:kashef_aldurar/quran/surahs.dart';

import 'home_test.dart' show pumpApp, openFeature;
import 'mushaf_test.dart' show loadRealMushaf;

Future<void> openMushaf(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  Mushaf.put(loadRealMushaf());
  addTearDown(() => Mushaf.put(null));
  await pumpApp(tester, prefs: prefs);
  await openFeature(tester, 'quran');
  await tester.pumpAndSettle();
  // كارت «القرآن الكريم» بيفتح على تبويب المصحف
  expect(find.byType(QuranScreen), findsOneWidget);
  expect(find.byType(MushafScreen), findsOneWidget);
}

/// الجزء اللي متلوّن (الآية اللي بتتقري) من نص السورة
List<String> litSpans(WidgetTester tester) {
  final rich = tester.widget<Text>(find.byKey(const ValueKey('mushaf_text'))).textSpan! as TextSpan;
  return [
    for (final c in rich.children!)
      if (c is TextSpan && c.style?.backgroundColor != null) c.text!,
  ];
}

void main() {
  setUp(() => Recitation.instance.resetForTest());
  tearDown(() => Recitation.instance.resetForTest());

  testWidgets('فهرس السور، وفتح سورة فيها البسملة، وتكبير الخط', (tester) async {
    await openMushaf(tester);
    expect(find.byKey(const ValueKey('mushaf_continue')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_2')));
    await tester.pumpAndSettle();
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_text')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mushaf_bigger')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    // بيفتكر آخر سورة
    expect(find.byKey(const ValueKey('mushaf_continue')), findsOneWidget);
  });

  testWidgets('الفاتحة مفيهاش بسملة زيادة، والتوبة مفيهاش بسملة', (tester) async {
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsNothing);
    final next = find.byKey(const ValueKey('mushaf_next'));
    await tester.scrollUntilVisible(next, 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsOneWidget);
  });

  testWidgets('سورة التوبة من غير بسملة', (tester) async {
    await openMushaf(tester, prefs: {'mushaf_last': 9});
    await tester.tap(find.byKey(const ValueKey('mushaf_continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsNothing);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('الآية اللي بتتقري بتتلوّن، والبسملة كمان', (tester) async {
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    expect(litSpans(tester), isEmpty);
    expect(find.byKey(const ValueKey('mushaf_tap_hint')), findsOneWidget);
    // الفاتحة مفيهاش بسملة قبلها: العنصر 2 = الآية 3
    Recitation.instance.debugPlaying(SurahIndex.byNumber(1)!, 2);
    await tester.pumpAndSettle();
    final ayat = loadRealMushaf().ayat(1);
    expect(litSpans(tester), [ayat[2]]);
    expect(find.byType(NowPlayingBar), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_tap_hint')), findsNothing);
    // القارئ كمّل للبقرة: المصحف بيقلب معاه، والبسملة هي اللي متلوّنة
    Recitation.instance.debugPlaying(SurahIndex.byNumber(2)!, 0);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_header')), findsOneWidget);
    final bism = tester.widget<Text>(find.byKey(const ValueKey('mushaf_bismillah')));
    expect(bism.style?.backgroundColor, isNotNull);
    expect(litSpans(tester), isEmpty);
    // وبعدها الآية الأولى
    Recitation.instance.debugPlaying(SurahIndex.byNumber(2)!, 1);
    await tester.pumpAndSettle();
    expect(litSpans(tester), [loadRealMushaf().ayat(2)[0]]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('زرار التشغيل في المصحف من غير صوت بيظهر رسالة بدل ما يقع', (tester) async {
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mushaf_play')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(Recitation.instance.surah?.number, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('التبويب اللي كنت عليه بيتفتح المرة الجاية', (tester) async {
    Mushaf.put(loadRealMushaf());
    addTearDown(() => Mushaf.put(null));
    await pumpApp(tester, prefs: {'quran_tab': 1});
    await tester.runAsync(() async {
      await SurahIndex.load();
      await RecitationDownloads.instance.ensureReady();
    });
    await openFeature(tester, 'quran');
    await tester.pumpAndSettle();
    expect(find.byType(QuranAudioScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quran_tab_read')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_list')), findsOneWidget);
  });
}
