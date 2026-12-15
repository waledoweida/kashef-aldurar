import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/content/content.dart';
import 'package:kashef_aldurar/salawat/salawat_screen.dart';
import 'package:kashef_aldurar/salawat/salawat_stats_screen.dart';
import 'package:kashef_aldurar/salawat/salawat_store.dart';

import 'home_test.dart' show pumpApp, openFeature, goBack;

String textOf(WidgetTester tester, String key) => tester.widget<Text>(find.byKey(ValueKey(key))).data!;

Future<void> tapButton(WidgetTester tester, int n) async {
  final tap = find.byKey(const ValueKey('salawat_tap'));
  await tester.ensureVisible(tap);
  for (var i = 0; i < n; i++) {
    await tester.tap(tap);
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('الزرار بيعدّ، والطريق للمليون والهدف اليومي بيتحدّثوا', (tester) async {
    await pumpApp(tester, prefs: {'sw_target': 3});
    await openFeature(tester, 'salawat');
    await tester.pumpAndSettle();
    expect(find.byType(SalawatScreen), findsOneWidget);
    expect(textOf(tester, 'salawat_form_text'), salawatForms.first.text);
    expect(textOf(tester, 'salawat_total'), '0');

    await tapButton(tester, 2);
    expect(textOf(tester, 'salawat_today'), '2');
    expect(textOf(tester, 'salawat_total'), '2');
    expect(textOf(tester, 'salawat_remaining'), 'المتبقي 999,998');
    expect(find.byKey(const ValueKey('salawat_goal_done')), findsNothing);

    await tapButton(tester, 1);
    await tester.pump();
    expect(find.byKey(const ValueKey('salawat_goal_done')), findsOneWidget);
    expect(textOf(tester, 'salawat_sum_today'), '3');
    await goBack(tester);
  });

  testWidgets('المحطة بتظهر رسالة لما العدّ يوصلها', (tester) async {
    await pumpApp(tester, prefs: {'sw_total': 999});
    await openFeature(tester, 'salawat');
    await tester.pumpAndSettle();
    await tapButton(tester, 1);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('salawat_milestone')), findsOneWidget);
    expect(find.text('1,000'), findsWidgets);
    await tester.tap(find.text('متابعة'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('salawat_milestone')), findsNothing);
    await goBack(tester);
  });

  testWidgets('الإعدادات: الصيغة الإبراهيمية والهدف والتذكير', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'salawat');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('salawat_settings_open')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('salawat_form_ibrahimi')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('salawat_target_500')));
    await tester.pumpAndSettle();
    final remind = find.byKey(const ValueKey('salawat_remind'));
    await tester.ensureVisible(remind);
    await tester.tap(remind);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('salawat_remind_time')), findsOneWidget);
    expect(find.textContaining('كل يوم الساعة'), findsOneWidget);

    await goBack(tester); // يقفل الإعدادات
    expect(textOf(tester, 'salawat_form_text'), salawatForms.last.text);
    expect(textOf(tester, 'salawat_goal'), 'هدفك اليوم 500');
    await goBack(tester);
  });

  testWidgets('الإحصائيات وفضل الصلاة من حصن المسلم', (tester) async {
    // الكتاب الحقيقي نفسه، عشان نتأكد إن الأحاديث بتظهر من الباب الصح
    ContentRepo.put(ContentRepo.parse('hisn', File('assets/data/hisn.json').readAsStringSync()));
    addTearDown(ContentRepo.clearCache);
    await pumpApp(tester);
    await openFeature(tester, 'salawat');
    await tester.pumpAndSettle();
    await tapButton(tester, 4);

    final stats = find.byKey(const ValueKey('salawat_stats_button'));
    await tester.ensureVisible(stats);
    await tester.tap(stats);
    await tester.pumpAndSettle();
    expect(find.byType(SalawatStatsScreen), findsOneWidget);
    expect(textOf(tester, 'stats_hero_today'), '4');
    expect(textOf(tester, 'salawat_stat_month'), '4');
    expect(textOf(tester, 'salawat_stat_last_month'), '0');
    await goBack(tester);

    final virtue = find.byKey(const ValueKey('salawat_virtue_button'));
    await tester.ensureVisible(virtue);
    await tester.tap(virtue);
    await tester.pumpAndSettle();
    expect(find.byType(SalawatVirtueScreen), findsOneWidget);
    expect(find.textContaining('مَنْ صَلَّى عَلَيَّ صَلاَةً صَلَّى اللَّهُ عَلَيْهِ بِهَا عَشْراً'), findsOneWidget);
    expect(find.textContaining('مسلم'), findsWidgets);
    await goBack(tester);
    await goBack(tester);
  });

  testWidgets('حدد هدفك: أي رقم بدل 3,000، ومفيش حلقة حوالين الزرار', (tester) async {
    await pumpApp(tester);
    await openFeature(tester, 'salawat');
    await tester.pumpAndSettle();
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('salawat_tap')), matching: find.byType(CircularProgressIndicator)),
        findsNothing);

    await tester.tap(find.byKey(const ValueKey('salawat_settings_open')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('salawat_target_3000')), findsNothing);
    final custom = find.byKey(const ValueKey('salawat_target_custom'));
    expect(find.descendant(of: custom, matching: find.text('حدد هدفك')), findsOneWidget);

    await tester.tap(custom);
    await tester.pumpAndSettle();
    // رقم بره الحدود: رسالة، والهدف مايتغيرش
    await tester.enterText(find.byKey(const ValueKey('salawat_custom_input')), '0');
    await tester.tap(find.byKey(const ValueKey('salawat_custom_save')));
    await tester.pumpAndSettle();
    expect(find.text('اكتب رقمًا من 1 إلى 100,000'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('salawat_custom_input')), '٢٥٠٠');
    await tester.tap(find.byKey(const ValueKey('salawat_custom_save')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: custom, matching: find.text('2,500')), findsOneWidget);

    await goBack(tester); // يقفل الإعدادات
    expect(textOf(tester, 'salawat_goal'), 'هدفك اليوم 2,500');
    await goBack(tester);
  });
}
