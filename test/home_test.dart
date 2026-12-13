import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/calculator/metal_prices.dart';
import 'package:kashef_aldurar/app_scope.dart';
import 'package:kashef_aldurar/features.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/main.dart';
import 'package:kashef_aldurar/prayer/prayer_screen.dart';
import 'package:kashef_aldurar/services/update_service.dart';
import 'package:kashef_aldurar/tasbeeh/tasbeeh_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// مقاس موبايل عادي (360×780) بدل شاشة الاختبار الافتراضية 800×600، عشان الاختبار يشوف اللي المستخدم بيشوفه
Future<void> pumpApp(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  UpdateService.enabled = false;
  MetalPriceService.fetcher = (_) async => null; // مفيش نت في الاختبارات
  final state = AppState.create(await SharedPreferences.getInstance(), firebaseReady: false);
  await tester.pumpWidget(KashefApp(state: state));
  await tester.pumpAndSettle();
}

Future<void> openFeature(WidgetTester tester, String id) async {
  final card = find.byKey(ValueKey('card_$id'));
  await tester.scrollUntilVisible(card, 150);
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  // مش pumpAndSettle: شاشة المواقيت فيها عدّاد كل ثانية
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// رجوع للشاشة اللي قبلها من الـ Navigator مباشرة (زرار الرجوع في AppBar بيختلف شكله من نسخة فلاتر للتانية)
Future<void> goBack(WidgetTester tester) async {
  tester.state<NavigatorState>(find.byType(Navigator)).pop();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('الرئيسية فيها كارت لكل ميزة وبالعربي من اليمين', (tester) async {
    await pumpApp(tester);
    expect(find.text('المحتوى الديني'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('المحتوى الديني'))), TextDirection.rtl);
    for (final f in features) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('card_${f.id}')), 150);
      expect(find.byKey(ValueKey('card_${f.id}')), findsOneWidget);
    }
  });

  testWidgets('الإنجليزي بيقلب الاتجاه', (tester) async {
    await pumpApp(tester, prefs: {'lang': 'en'});
    expect(find.text('Religious Content'), findsOneWidget);
    expect(Directionality.of(tester.element(find.text('Religious Content'))), TextDirection.ltr);
    S.lang = 'ar';
  });

  testWidgets('الخط الكبير (1.2) مابيخرّجش الكلام برّه كروت الرئيسية', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await pumpApp(tester);
    for (final f in features) {
      await tester.scrollUntilVisible(find.byKey(ValueKey('card_${f.id}')), 150);
    }
    // أي overflow بيرمي خطأ والاختبار بيقع لوحده
    expect(tester.takeException(), isNull);
  });

  testWidgets('السبحة بتعدّ من غير نت', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'tasbeeh');
    expect(find.byType(TasbeehScreen), findsOneWidget);
    final tap = find.byKey(const ValueKey('tasbeeh_tap'));
    await tester.ensureVisible(tap);
    for (var i = 0; i < 3; i++) {
      await tester.tap(tap);
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.widget<Text>(find.byKey(const ValueKey('round_count'))).data, '3');
    // نقفل الشاشة عشان تايمر إرسال التسبيحات يتلغي
    await goBack(tester);
  });

  testWidgets('المواقيت بتظهر من أول فتحة (القاهرة)', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'prayer');
    expect(find.byType(PrayerScreen), findsOneWidget);
    expect(find.textContaining('القاهرة'), findsWidgets);
    expect(find.byKey(const ValueKey('countdown')), findsOneWidget);
    // التايمر بيتقفل مع الشاشة
    await goBack(tester);
  });
}
