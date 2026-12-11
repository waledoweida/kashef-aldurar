import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/content/content.dart';
import 'package:kashef_aldurar/l10n/strings.dart';

import 'content_test.dart' show sampleBook, sampleAdhkar;
import 'home_test.dart' show pumpApp, openFeature;

void main() {
  tearDown(ContentRepo.clearCache);

  testWidgets('من غير محتوى: رسالة واضحة بدل نص من الذاكرة', (tester) async {
    await pumpApp(tester);
    for (final id in ['morning', 'hisn', 'nawawi', 'fadail', 'islam']) {
      await openFeature(tester, id);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('content_empty')), findsOneWidget, reason: id);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('الأذكار: العدّاد والتقدّم', (tester) async {
    ContentRepo.put(ContentRepo.parse('morning', sampleAdhkar));
    await pumpApp(tester);
    await openFeature(tester, 'morning');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const ValueKey('adhkar_count'))).data, '0 / 1');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('count_1')));
      await tester.pumpAndSettle();
    }
    expect(tester.widget<Text>(find.byKey(const ValueKey('adhkar_count'))).data, S.t('content_all_done'));
    await tester.tap(find.byKey(const ValueKey('adhkar_reset')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const ValueKey('adhkar_count'))).data, '0 / 1');
  });

  testWidgets('كتاب أبواب: الأبواب، والعناصر، والمفضّلة، والبحث', (tester) async {
    ContentRepo.put(ContentRepo.parse('hisn', sampleBook));
    await pumpApp(tester);
    await openFeature(tester, 'hisn');
    await tester.pumpAndSettle();
    expect(find.text('الباب الأول'), findsOneWidget);
    expect(find.text('مصدر تجربة', findRichText: true), findsNothing);
    await tester.tap(find.byKey(const ValueKey('section_1')));
    await tester.pumpAndSettle();
    // الذكر اللي ليه تكرار عليه عدّاد، واللي مرة واحدة مالوش
    expect(find.byKey(const ValueKey('count_1.1')), findsOneWidget);
    expect(find.byKey(const ValueKey('count_1.2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('fav_1.1')));
    await tester.pumpAndSettle();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('book_favorites')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item_1.1')), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('book_search_toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('book_search')), 'اجابه');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('item_2.1')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('book_search')), 'كلمة مش موجودة');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('search_empty')), findsOneWidget);
  });

  testWidgets('الدين الإسلامي: «خلصت الباب» بتعلّم على الباب', (tester) async {
    ContentRepo.put(ContentRepo.parse('islam', sampleBook));
    await pumpApp(tester);
    await openFeature(tester, 'islam');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section_done')));
    await tester.pumpAndSettle();
    expect(find.text(S.t('content_section_finished')), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('section_2')), matching: find.byIcon(Icons.check_rounded)),
        findsOneWidget);
  });

  testWidgets('الأربعين: باب واحد بيعرض الأحاديث على طول، وعلامة «اتحفظ»', (tester) async {
    ContentRepo.put(ContentRepo.parse('nawawi', '{"source": "س", "sections": [{"title": "", "items": [{"id": "1", "title": "ح", "text": "نص"}]}]}'));
    await pumpApp(tester);
    await openFeature(tester, 'nawawi');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mark_1')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(find.byKey(const ValueKey('mark_1'))).selected, isTrue);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    ContentRepo.put(ContentRepo.parse('hisn', sampleBook));
    ContentRepo.put(ContentRepo.parse('morning', sampleAdhkar));
    await pumpApp(tester);
    await openFeature(tester, 'hisn');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('section_1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await openFeature(tester, 'morning');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
