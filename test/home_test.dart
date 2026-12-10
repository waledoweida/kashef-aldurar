import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/app_scope.dart';
import 'package:kashef_aldurar/features.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/main.dart';
import 'package:kashef_aldurar/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> pumpApp(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  UpdateService.enabled = false;
  final state = AppState.create(await SharedPreferences.getInstance(), firebaseReady: false);
  await tester.pumpWidget(KashefApp(state: state));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('الرئيسية فيها كارت لكل ميزة وبالعربي من اليمين', (tester) async {
    await pumpApp(tester);
    expect(find.text('المحتوى الديني'), findsOneWidget);
    for (final f in features) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('card_${f.id}')), 200);
      expect(find.byKey(ValueKey('card_${f.id}')), findsOneWidget);
    }
    final dir = Directionality.of(tester.element(find.text('المحتوى الديني')));
    expect(dir, TextDirection.rtl);
  });

  testWidgets('الإنجليزي بيقلب الاتجاه', (tester) async {
    await pumpApp(tester, prefs: {'lang': 'en'});
    expect(find.text('Religious Content'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Religious Content'))), TextDirection.ltr);
    S.lang = 'ar';
  });

  testWidgets('السبحة بتعدّ من غير نت', (tester) async {
    await pumpApp(tester);
    await tester.scrollUntilVisible(find.byKey(const ValueKey('card_tasbeeh')), 200);
    await tester.tap(find.byKey(const ValueKey('card_tasbeeh')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const ValueKey('tasbeeh_tap')));
      await tester.pump();
    }
    expect(find.descendant(of: find.byKey(const ValueKey('round_count')), matching: find.text('3')), findsOneWidget);
    // نقفل الشاشة عشان تايمر إرسال التسبيحات يتلغي
    await tester.pageBack();
    await tester.pumpAndSettle();
  });

  testWidgets('المواقيت بتظهر من أول فتحة (القاهرة)', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('card_prayer')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('القاهرة'), findsOneWidget);
    expect(find.byKey(const ValueKey('countdown')), findsOneWidget);
    // التايمر بيتقفل مع الشاشة
    await tester.pageBack();
    await tester.pumpAndSettle();
  });
}
