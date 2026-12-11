// جولة آلية على المحاكي: بتفتح كل شاشة، وتطبع SHOT:<الاسم> عشان tool/device_test.sh
// ياخد صورة للشاشة بـ adb من برّه. مابنستخدمش takeScreenshot لأنه بيحوّل سطح فلاتر لصورة
// (نفس فكرة toImage) وده ممنوع في المشروع لأنه بيقفل التطبيق على موبايلات كتير.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kashef_aldurar/app_scope.dart';
import 'package:kashef_aldurar/features.dart';
import 'package:kashef_aldurar/main.dart';
import 'package:kashef_aldurar/services/update_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> shot(WidgetTester tester, String name) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
  // ignore: avoid_print
  print('SHOT:$name');
  // وقت كفاية لـ adb ياخد الصورة قبل ما نكمّل
  await Future<void>.delayed(const Duration(seconds: 3));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('جولة في كل الشاشات', (tester) async {
    SharedPreferences.setMockInitialValues({});
    UpdateService.enabled = false;
    final state = AppState.create(await SharedPreferences.getInstance(), firebaseReady: false);
    await tester.pumpWidget(KashefApp(state: state));
    await shot(tester, '01_home');

    var i = 2;
    for (final f in features) {
      final card = find.byKey(ValueKey('card_${f.id}'));
      await tester.scrollUntilVisible(card, 150);
      await tester.ensureVisible(card);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(card);
      // شاشة المواقيت فيها عدّاد كل ثانية فـ pumpAndSettle مش هيخلص؛ pump بوقت محدد
      await tester.pump(const Duration(seconds: 1));
      if (f.id == 'tasbeeh') {
        await tester.ensureVisible(find.byKey(const ValueKey('tasbeeh_tap')));
        for (var k = 0; k < 7; k++) {
          await tester.tap(find.byKey(const ValueKey('tasbeeh_tap')));
          await tester.pump(const Duration(milliseconds: 80));
        }
      }
      // ignore: avoid_print
      print('SHOT:${i.toString().padLeft(2, '0')}_${f.id}');
      await Future<void>.delayed(const Duration(seconds: 3));
      i++;
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump(const Duration(seconds: 1));
    }
    // ignore: avoid_print
    print('TOUR_DONE');
  });
}
