import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/mushaf_screen.dart';
import 'package:kashef_aldurar/quran/quran_audio_screen.dart';
import 'package:kashef_aldurar/quran/quran_screen.dart';
import 'package:kashef_aldurar/quran/recitation.dart';
import 'package:kashef_aldurar/quran/recitation_downloads.dart';
import 'package:kashef_aldurar/quran/surahs.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

Future<void> openSurah(WidgetTester tester, int n) async {
  final tile = find.byKey(ValueKey('mushaf_surah_$n'));
  await tester.scrollUntilVisible(tile, 300, scrollable: find.byType(Scrollable).last);
  await tester.tap(tile);
  await tester.pumpAndSettle();
  expect(find.byType(MushafReaderScreen), findsOneWidget);
}

/// الجزء اللي متلوّن (الآية اللي بتتقري) من نص السورة في الصفحة
List<String> litSpans(WidgetTester tester, int page, int surah) {
  final rich = tester.widget<Text>(find.byKey(ValueKey('mushaf_text_${page}_$surah'))).textSpan! as TextSpan;
  return [
    for (final c in rich.children!)
      if (c is TextSpan && c.style?.backgroundColor != null) c.text!,
  ];
}

Finder pageNo(int p) => find.byKey(ValueKey('mushaf_page_no_$p'));

/// يقلّب للصفحة اللي بعدها: بالعربي الصفحة الجاية على الشمال فبنسحب لليمين، وبالإنجليزي العكس
Future<void> nextPage(WidgetTester tester) async {
  final pager = find.byKey(const ValueKey('mushaf_pager'));
  final rtl = Directionality.of(tester.element(pager)) == TextDirection.rtl;
  await tester.fling(pager, Offset(rtl ? 200 : -200, 0), 1000);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => Recitation.instance.resetForTest());
  tearDown(() => Recitation.instance.resetForTest());

  testWidgets('فهرس السور بيفتح على صفحة السورة، وبيفتكر الصفحة', (tester) async {
    await openMushaf(tester);
    expect(find.byKey(const ValueKey('mushaf_continue')), findsNothing);
    await openSurah(tester, 2);
    expect(find.byKey(const ValueKey('mushaf_header_2')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_bismillah_2')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_text_2_2')), findsOneWidget);
    expect(pageNo(2), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mushaf_bigger')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_continue')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('mushaf_page'), 2);
  });

  testWidgets('التقليب للجنب: من الفاتحة للصفحة اللي بعدها', (tester) async {
    await openMushaf(tester);
    await openSurah(tester, 1);
    expect(pageNo(1), findsOneWidget);
    // الفاتحة مفيهاش بسملة زيادة
    expect(find.byKey(const ValueKey('mushaf_bismillah_1')), findsNothing);
    await nextPage(tester);
    expect(pageNo(2), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_bismillah_2')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('mushaf_page'), 2);
  });

  testWidgets('اللي كان محفوظ له آخر سورة بس بيكمّل من أول صفحتها، والتوبة من غير بسملة', (tester) async {
    await openMushaf(tester, prefs: {'mushaf_last': 9});
    await tester.tap(find.byKey(const ValueKey('mushaf_continue')));
    await tester.pumpAndSettle();
    final page = loadRealMushaf().pageOf(9, 1);
    expect(pageNo(page), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_header_9')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_bismillah_9')), findsNothing);
  });

  testWidgets('التقليب لتحت: بيفتح على نفس الصفحة وبيفتكر الاختيار', (tester) async {
    await openMushaf(tester);
    await openSurah(tester, 36);
    final page = loadRealMushaf().pageOf(36, 1);
    await tester.tap(find.byKey(const ValueKey('mushaf_mode')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_scroll')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_pager')), findsNothing);
    expect(find.byKey(const ValueKey('mushaf_header_36')), findsOneWidget);
    // نسحب لتحت لحد الصفحة اللي بعدها
    await tester.scrollUntilVisible(pageNo(page + 1), 400, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('mushaf_mode'), 'scroll');
    // نرجع ونفتح تاني: لسه لتحت
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await openSurah(tester, 67);
    expect(find.byKey(const ValueKey('mushaf_scroll')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_header_67')), findsOneWidget);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2 في الوضعين', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openMushaf(tester);
    await openSurah(tester, 1);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('mushaf_mode')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('الآية اللي بتتقري بتتلوّن، والصفحة بتقلب مع القارئ', (tester) async {
    await openMushaf(tester);
    await openSurah(tester, 1);
    expect(litSpans(tester, 1, 1), isEmpty);
    expect(find.byKey(const ValueKey('mushaf_tap_hint')), findsOneWidget);
    // الفاتحة مفيهاش بسملة قبلها: العنصر 2 = الآية 3
    Recitation.instance.debugPlaying(SurahIndex.byNumber(1)!, 2);
    await tester.pumpAndSettle();
    final m = loadRealMushaf();
    expect(litSpans(tester, 1, 1), [m.ayat(1)[2]]);
    expect(find.byType(NowPlayingBar), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_tap_hint')), findsNothing);
    // القارئ كمّل للبقرة: المصحف بيقلب معاه، والبسملة هي اللي متلوّنة
    Recitation.instance.debugPlaying(SurahIndex.byNumber(2)!, 0);
    await tester.pumpAndSettle();
    expect(pageNo(2), findsOneWidget);
    final bism = tester.widget<Text>(find.byKey(const ValueKey('mushaf_bismillah_2')));
    expect(bism.style?.backgroundColor, isNotNull);
    expect(litSpans(tester, 2, 2), isEmpty);
    Recitation.instance.debugPlaying(SurahIndex.byNumber(2)!, 1);
    await tester.pumpAndSettle();
    expect(litSpans(tester, 2, 2), [m.ayat(2)[0]]);
    // الآية 6 من البقرة في الصفحة 3 (العنصر 6 لأن البسملة الأول)
    Recitation.instance.debugPlaying(SurahIndex.byNumber(2)!, 6);
    await tester.pumpAndSettle();
    expect(pageNo(m.pageOf(2, 6)), findsOneWidget);
    expect(litSpans(tester, m.pageOf(2, 6), 2), [m.ayat(2)[5]]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('لو قلّبت بنفسك لمكان تاني المصحف مايرجعكش للقارئ', (tester) async {
    await openMushaf(tester);
    await openSurah(tester, 1);
    Recitation.instance.debugPlaying(SurahIndex.byNumber(1)!, 0);
    await tester.pumpAndSettle();
    await nextPage(tester);
    await nextPage(tester);
    expect(pageNo(3), findsOneWidget);
    Recitation.instance.debugPlaying(SurahIndex.byNumber(1)!, 1);
    await tester.pumpAndSettle();
    expect(pageNo(3), findsOneWidget);
  });

  testWidgets('زرار التشغيل بيبدأ من أول الصفحة ومن غير صوت مايقعش', (tester) async {
    await openMushaf(tester);
    await openSurah(tester, 1);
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
