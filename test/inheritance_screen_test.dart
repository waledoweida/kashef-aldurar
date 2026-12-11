import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/inheritance_screen.dart';
import 'package:kashef_aldurar/l10n/strings.dart';

import 'home_test.dart' show pumpApp, openFeature;

final _list = find.descendant(of: find.byKey(const ValueKey('inh_list')), matching: find.byType(Scrollable)).first;

Future<void> see(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  final pos = tester.state<ScrollableState>(_list).position;
  for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
    pos.jumpTo(pos.pixels >= pos.maxScrollExtent ? 0 : (pos.pixels + 300).clamp(0, pos.maxScrollExtent));
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await see(tester, key);
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> openInheritance(WidgetTester tester) async {
  await pumpApp(tester);
  await openFeature(tester, 'calculator');
  await tester.pumpAndSettle();
  final open = find.byKey(const ValueKey('inheritance_open'));
  final calcList = find.descendant(of: find.byKey(const ValueKey('calc_list')), matching: find.byType(Scrollable)).first;
  await tester.scrollUntilVisible(open, 300, scrollable: calcList);
  await tester.ensureVisible(open);
  await tester.pumpAndSettle();
  await tester.tap(open);
  await tester.pumpAndSettle();
  expect(find.byType(InheritanceScreen), findsOneWidget);
}

String fracOf(WidgetTester tester, String heir) =>
    tester.widget<Text>(find.byKey(ValueKey('inh_frac_$heir'))).data!;

void main() {
  testWidgets('زوجة وابن وبنت ومعاهم مبلغ التركة', (tester) async {
    await openInheritance(tester);
    await tester.enterText(find.byKey(const ValueKey('inh_estate')), '240000');
    await tapKey(tester, 'heir_wife_plus');
    await tapKey(tester, 'heir_son_plus');
    await tapKey(tester, 'heir_daughter_plus');
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_share_wife');
    expect(fracOf(tester, 'wife'), '1/8');
    expect(tester.widget<Text>(find.byKey(const ValueKey('inh_amount_wife'))).data, '30,000');
    await see(tester, 'inh_share_son');
    expect(fracOf(tester, 'son'), '7/12');
    expect(tester.widget<Text>(find.byKey(const ValueKey('inh_amount_son'))).data, '140,000');
    await see(tester, 'inh_share_daughter');
    expect(tester.widget<Text>(find.byKey(const ValueKey('inh_amount_daughter'))).data, '70,000');
  });

  testWidgets('الزوج والزوجة مايجتمعوش، والعول بيظهر', (tester) async {
    await openInheritance(tester);
    await tapKey(tester, 'heir_wife_plus');
    await tapKey(tester, 'heir_husband');
    expect(tester.widget<Text>(find.byKey(const ValueKey('heir_wife_count'))).data, '0');
    await tapKey(tester, 'heir_fullSister_plus');
    await tapKey(tester, 'heir_fullSister_plus');
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_share_husband');
    expect(fracOf(tester, 'husband'), '3/7');
    await see(tester, 'inh_awl');
    expect(find.text(S.t('inh_note_awl')), findsOneWidget);
  });

  testWidgets('المحجوب بيظهر مع السبب، والمسائل الخلافية بتترفض', (tester) async {
    await openInheritance(tester);
    await tapKey(tester, 'heir_son_plus');
    await tapKey(tester, 'heir_fullBrother_plus');
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_blocked_fullBrother');
    expect(find.textContaining(S.t('inh_block_byMaleDescendant')), findsOneWidget);

    await tapKey(tester, 'inh_reset');
    await tapKey(tester, 'heir_grandfather');
    await tapKey(tester, 'heir_fullBrother_plus');
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_problem');
    expect(find.text(S.t('inh_problem_grandfatherWithSiblings')), findsOneWidget);
  });

  testWidgets('من غير ورثة: رسالة', (tester) async {
    await openInheritance(tester);
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_problem');
    expect(find.text(S.t('inh_problem_none')), findsOneWidget);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openInheritance(tester);
    await tapKey(tester, 'heir_wife_plus');
    await tapKey(tester, 'heir_daughter_plus');
    await tapKey(tester, 'heir_daughter_plus');
    await tapKey(tester, 'heir_father');
    await tapKey(tester, 'heir_mother');
    await see(tester, 'inh_estate');
    await tester.enterText(find.byKey(const ValueKey('inh_estate')), '27000');
    await tapKey(tester, 'inh_calc');
    await see(tester, 'inh_share_daughter');
    expect(fracOf(tester, 'daughter'), '16/27');
    await see(tester, 'inh_awl');
    expect(tester.takeException(), isNull);
  });
}
