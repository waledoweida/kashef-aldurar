import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/calculator_screen.dart';
import 'package:kashef_aldurar/l10n/strings.dart';

import 'home_test.dart' show pumpApp, openFeature;

/// الـ Scrollable بتاع الليستة نفسها، مش بتاع خانات الكتابة
final _list = find.descendant(of: find.byKey(const ValueKey('calc_list')), matching: find.byType(Scrollable)).first;

Future<void> fill(WidgetTester tester, String key, String text) async {
  await seeResult(tester, key);
  await tester.enterText(find.byKey(ValueKey(key)), text);
}

Future<void> calc(WidgetTester tester) async {
  await seeResult(tester, 'zakat_calc');
  await tester.tap(find.byKey(const ValueKey('zakat_calc')));
  await tester.pumpAndSettle();
}

/// بتنزل لحد كارت النتيجة أو رسالة المشكلة. بنحرّك الليستة نفسها بدل السحب
/// عشان السحب ممكن يبدأ فوق خانة كتابة ويضيع.
Future<void> seeResult(WidgetTester tester, String key) async {
  final target = find.byKey(ValueKey(key));
  final pos = tester.state<ScrollableState>(_list).position;
  for (var i = 0; i < 40 && target.evaluate().isEmpty; i++) {
    // لو وصلنا للآخر ومالقيناهوش يبقى فوق: نرجع للأول وننزل تاني
    pos.jumpTo(pos.pixels >= pos.maxScrollExtent ? 0 : (pos.pixels + 300).clamp(0, pos.maxScrollExtent));
    await tester.pump();
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
}

void main() {
  test('قراءة الأرقام العربي والفواصل', () {
    expect(parseAmount('١٢٣٤٥'), 12345);
    expect(parseAmount('12,500.5'), 12500.5);
    expect(parseAmount('٣٫٥'), 3.5);
    expect(parseAmount(''), 0);
    expect(parseAmount('abc').isNaN, isTrue);
    expect(formatMoney(1234567.5), '1,234,567.5');
    expect(formatMoney(8500), '8,500');
  });

  testWidgets('الحاسبة بتطلع الزكاة لما المال يوصل النصاب', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'calculator');
    expect(find.byType(CalculatorScreen), findsOneWidget);
    await fill(tester, 'zakat_cash', '400000');
    await fill(tester, 'zakat_gold_price', '4000');
    await calc(tester);
    await seeResult(tester, 'zakat_result');
    expect(tester.widget<Text>(find.byKey(const ValueKey('zakat_amount'))).data, '10,000');
    await seeResult(tester, 'inheritance_open');
    expect(find.text(S.t('inheritance_sub')), findsOneWidget);
  });

  testWidgets('أقل من النصاب: مفيش زكاة، ومن غير سعر: رسالة', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'calculator');
    await fill(tester, 'zakat_cash', '1000');
    await calc(tester);
    await seeResult(tester, 'zakat_problem');
    expect(find.text(S.t('zakat_need_gold_price')), findsOneWidget);

    await fill(tester, 'zakat_gold_price', '4000');
    await calc(tester);
    await seeResult(tester, 'zakat_result');
    expect(find.text(S.t('zakat_not_due')), findsOneWidget);
    expect(find.byKey(const ValueKey('zakat_amount')), findsNothing);
  });

  testWidgets('السعر اللي اتكتب بيتحفظ للمرة الجاية', (tester) async {
    await pumpApp(tester, prefs: {'zakat_gold_price': 4100.0, 'zakat_basis': 'silver'});
    await openFeature(tester, 'calculator');
    expect(find.text('4,100'), findsOneWidget);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2 من غير overflow', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpApp(tester);
    await openFeature(tester, 'calculator');
    await fill(tester, 'zakat_cash', '999999999');
    await fill(tester, 'zakat_gold_price', '4000');
    await calc(tester);
    await seeResult(tester, 'zakat_result');
    expect(tester.takeException(), isNull);
  });

  testWidgets('بالإنجليزي', (tester) async {
    await pumpApp(tester, prefs: {'lang': 'en'});
    await openFeature(tester, 'calculator');
    expect(find.text('Zakat on wealth'), findsOneWidget);
    S.lang = 'ar';
  });
}
