import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/tasbeeh/tasbeeh_stats_screen.dart';

import 'home_test.dart' show pumpApp, openFeature;

Future<void> tapRing(WidgetTester tester, int n) async {
  final tap = find.byKey(const ValueKey('tasbeeh_tap'));
  await tester.ensureVisible(tap);
  for (var i = 0; i < n; i++) {
    await tester.tap(tap);
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// يقلّب شريط الأذكار لأوله أو لآخره (آخره فيه أذكار المستخدم وزرار الإضافة)
Future<void> pickerTo(WidgetTester tester, {required bool end}) async {
  final page = find.descendant(of: find.byKey(const ValueKey('tasbeeh_list')), matching: find.byType(Scrollable)).first;
  tester.state<ScrollableState>(page).position.jumpTo(0);
  await tester.pumpAndSettle();
  final picker = find.descendant(of: find.byKey(const ValueKey('tasbeeh_picker')), matching: find.byType(Scrollable));
  final pos = tester.state<ScrollableState>(picker).position;
  // القائمة كسولة: أقصى مسافة بتتحسب صح بعد ما الشرائح تتبني، فبنقفز كذا مرة
  for (var i = 0; i < 3; i++) {
    pos.jumpTo(end ? pos.maxScrollExtent : 0);
    await tester.pumpAndSettle();
  }
}

String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

void main() {
  testWidgets('المستخدم يضيف ذكره ويعدّه لوحده، ويعدّله ويمسحه', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'tasbeeh');
    await tester.pumpAndSettle();
    await tapRing(tester, 2);

    final add = find.byKey(const ValueKey('tasbeeh_add'));
    await pickerTo(tester, end: true);
    await tester.tap(add);
    await tester.pumpAndSettle();
    // فاضي: مايتحفظش
    await tester.tap(find.byKey(const ValueKey('tasbeeh_text_save')));
    await tester.pumpAndSettle();
    expect(find.text('اكتب الذكر الأول'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('tasbeeh_text')), 'رَبِّ اغْفِرْ لِي');
    await tester.tap(find.byKey(const ValueKey('tasbeeh_text_save')));
    await tester.pumpAndSettle();

    expect(textOf(tester, 'tasbeeh_current'), 'رَبِّ اغْفِرْ لِي');
    expect(textOf(tester, 'round_count'), '0');
    await tapRing(tester, 3);
    await tester.pumpAndSettle();
    expect(textOf(tester, 'round_count'), '3');
    expect(textOf(tester, 'summary_today'), '3');
    expect(textOf(tester, 'summary_total'), '3');

    // الرجوع لسبحان الله بيكمّل دورتها
    await pickerTo(tester, end: false);
    await tester.tap(find.byKey(const ValueKey('dhikr_subhan')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'round_count'), '2');
    expect(find.byKey(const ValueKey('tasbeeh_delete')), findsNothing);

    // تعديل ومسح ذكر المستخدم
    final mine = find.byWidgetPredicate((w) => w is ChoiceChip && '${w.key}'.contains('dhikr_c_'));
    await pickerTo(tester, end: true);
    await tester.tap(mine);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tasbeeh_edit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('tasbeeh_text')), 'سُبْحَانَ اللَّهِ');
    await tester.tap(find.byKey(const ValueKey('tasbeeh_text_save')));
    await tester.pumpAndSettle();
    expect(find.text('الذكر ده موجود قبل كده'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('tasbeeh_text')), 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ');
    await tester.tap(find.byKey(const ValueKey('tasbeeh_text_save')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'tasbeeh_current'), 'رَبِّ اغْفِرْ لِي وَتُبْ عَلَيَّ');
    expect(textOf(tester, 'round_count'), '3');

    await tester.tap(find.byKey(const ValueKey('tasbeeh_delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tasbeeh_delete_ok')));
    await tester.pumpAndSettle();
    expect(mine, findsNothing);
    expect(textOf(tester, 'tasbeeh_current'), 'سُبْحَانَ اللَّهِ');
    expect(tester.takeException(), isNull);
  });

  testWidgets('شاشة الإحصائيات: الكل ولكل ذكر، والفترات، والترتيب', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'tasbeeh');
    await tester.pumpAndSettle();
    await tapRing(tester, 4);
    await tester.tap(find.byKey(const ValueKey('dhikr_hamd')));
    await tester.pumpAndSettle();
    await tapRing(tester, 2);

    await tester.tap(find.byKey(const ValueKey('tasbeeh_stats_open')));
    await tester.pumpAndSettle();
    expect(find.byType(TasbeehStatsScreen), findsOneWidget);
    expect(textOf(tester, 'stats_hero_today'), '6');
    expect(textOf(tester, 'stats_today'), '6');
    expect(textOf(tester, 'stats_yesterday'), '0');
    expect(textOf(tester, 'stats_week'), '6');
    expect(textOf(tester, 'stats_month'), '6');
    expect(textOf(tester, 'stats_year'), '6');
    expect(textOf(tester, 'stats_streak'), '1');
    expect(textOf(tester, 'stats_best'), '6');

    // الترتيب: سبحان الله الأول، ودوسة عليه بتفتح إحصائياته لوحده
    final rows = find.byWidgetPredicate((w) => '${w.key}'.contains('rank_row_'));
    final list = find.descendant(of: find.byKey(const ValueKey('stats_list')), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.byKey(const ValueKey('rank_row_hamd')), 200, scrollable: list);
    expect(rows, findsNWidgets(2));
    expect(tester.getTopLeft(find.byKey(const ValueKey('rank_row_subhan'))).dy,
        lessThan(tester.getTopLeft(find.byKey(const ValueKey('rank_row_hamd'))).dy));
    await tester.tap(find.byKey(const ValueKey('rank_yesterday')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rank_empty')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rank_today')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('rank_row_hamd')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'stats_title'), 'الْحَمْدُ لِلَّهِ');
    expect(textOf(tester, 'stats_today'), '2');
    expect(textOf(tester, 'stats_total'), '2');

    await tester.tap(find.text('شهر'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
