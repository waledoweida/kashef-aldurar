import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/content/content.dart';
import 'package:kashef_aldurar/l10n/strings.dart';

import 'content_test.dart' show sampleBook, sampleAdhkar;
import 'home_test.dart' show pumpApp, openFeature;

// كتب فاضية للاختبار: الملفات الحقيقية بقت فيها محتوى، وحالة «مفيش محتوى» لسه لازم تتغطى
const emptyBook = '{"source": "", "sections": []}';
const emptyAdhkar = '{"source": "", "morning": [], "evening": []}';

void main() {
  tearDown(ContentRepo.clearCache);

  testWidgets('من غير محتوى: رسالة واضحة بدل نص من الذاكرة', (tester) async {
    // الملفات الحقيقية بقى فيها محتوى، فبنحط كتب فاضية في الكاش عشان نختبر حالة «مفيش محتوى» نفسها
    for (final id in ['morning', 'hisn', 'nawawi']) {
      ContentRepo.put(ContentRepo.parse(id, id == 'morning' ? emptyAdhkar : emptyBook));
    }
    await pumpApp(tester);
    for (final id in ['morning', 'hisn', 'nawawi']) {
      await openFeature(tester, id);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('content_empty')), findsOneWidget, reason: id);
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('الأذكار: ذكر في الصفحة، والعدّاد الكبير، والانتقال لوحده', (tester) async {
    // ذكرين: الأول بيتكرر 3 مرات، والتاني مرة واحدة وفيه تشكيل وحروف زخرفة من ملف وورد
    const two = '{"source": "س", "morning": ['
        '{"id": 1, "text": "أ", "count": 3},'
        '{"id": 2, "text": "\\uFB51\\uFB53\\uFB53 قُلْ هُوَ", "count": 1, "source": "تخريج تجربة"}'
        '], "evening": []}';
    ContentRepo.put(ContentRepo.parse('morning', two));
    await pumpApp(tester);
    await openFeature(tester, 'morning');
    await tester.pumpAndSettle();
    Text count() => tester.widget<Text>(find.byKey(const ValueKey('adhkar_count')));
    Text position() => tester.widget<Text>(find.byKey(const ValueKey('adhkar_position')));
    expect(position().data, '1 ${S.t('adhkar_of')} 2');
    expect(count().data, '${S.t('adhkar_finished')} 0');
    expect(find.text(S.repeatTimes(3)), findsOneWidget);
    expect(find.text('3'), findsOneWidget, reason: 'العدّاد بيعرض الباقي');

    // ضغطتين على العدّاد وضغطة على الذكر نفسه: يخلص وينقل للتاني لوحده
    await tester.tap(find.byKey(const ValueKey('adhkar_counter')));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('adhkar_counter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('page_tap_1')));
    await tester.pumpAndSettle();
    expect(count().data, '${S.t('adhkar_finished')} 1');
    expect(position().data, '2 ${S.t('adhkar_of')} 2');

    // حروف الزخرفة اتشالت، والتشكيل بيستخبى من القائمة
    final text = find.byKey(const ValueKey('dhikr_text_2'));
    expect(tester.widget<Text>(text).data, '$basmala قُلْ هُوَ');
    await tester.tap(find.byKey(const ValueKey('adhkar_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('adhkar_tashkeel')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(text).data, '${stripTashkeel(basmala)} قل هو');

    // تكبير الخط
    final before = tester.widget<Text>(text).style!.fontSize!;
    await tester.tap(find.byKey(const ValueKey('adhkar_font_larger')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(text).style!.fontSize, before + 2);

    // آخر ذكر: تطلع رسالة «تقبّل الله منك»، و«من الأول» بيصفّر ويرجع للأول
    await tester.tap(find.byKey(const ValueKey('adhkar_counter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('adhkar_done_sheet')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('adhkar_again')));
    await tester.pumpAndSettle();
    expect(count().data, '${S.t('adhkar_finished')} 0');
    expect(position().data, '1 ${S.t('adhkar_of')} 2');

    // السهم للي بعده، والتخريج كامل لما تدوس عليه
    await tester.tap(find.byKey(const ValueKey('adhkar_next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('source_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('adhkar_source_full')), findsOneWidget);
  });

  testWidgets('أذكار المساء: صيغة المساء من حاشية الكتاب بتظهر في الكارت، ومش في التخريج', (tester) async {
    const book = '{"source": "س", "morning": [], "evening": ['
        '{"id": 1, "text": "أَصْبَحْنَا", "count": 1, "source": "وإذا أمسى قال: أمسينا. | () مسلم، 4/ 2088"}'
        ']}';
    ContentRepo.put(ContentRepo.parse('evening', book));
    await pumpApp(tester);
    await openFeature(tester, 'evening');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('evening_1')), findsOneWidget);
    expect(find.text('أمسينا.'), findsOneWidget);
    expect(find.text('مسلم، 4/ 2088'), findsOneWidget, reason: 'التخريج من غير سطر المساء');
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
    // الباب بيتفتح زي أذكار الصباح: دعاء في الصفحة وعدّاد كبير، وعنوان الباب فوق
    Text position() => tester.widget<Text>(find.byKey(const ValueKey('adhkar_position')));
    expect(position().data, '1 ${S.t('adhkar_of')} 2');
    expect(find.text('الباب الأول'), findsOneWidget);
    expect(find.text(S.repeatTimes(3)), findsOneWidget);
    // تذكير الصباح والمساء مش في حصن المسلم
    await tester.tap(find.byKey(const ValueKey('adhkar_menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('adhkar_alert')), findsNothing);
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('adhkar_counter')));
      await tester.pumpAndSettle();
    }
    expect(position().data, '2 ${S.t('adhkar_of')} 2', reason: 'خلص الأول فراح للتاني لوحده');
    await tester.tap(find.byKey(const ValueKey('adhkar_prev')));
    await tester.pumpAndSettle();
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
