import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/mushaf_screen.dart';

import 'home_test.dart' show pumpApp, openFeature;
import 'mushaf_test.dart' show loadRealMushaf;

Future<void> openMushaf(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
  Mushaf.put(loadRealMushaf());
  addTearDown(() => Mushaf.put(null));
  await pumpApp(tester, prefs: prefs);
  await openFeature(tester, 'mushaf');
  await tester.pumpAndSettle();
  expect(find.byType(MushafScreen), findsOneWidget);
}

void main() {
  testWidgets('فهرس السور، وفتح سورة فيها البسملة، وتكبير الخط', (tester) async {
    await openMushaf(tester);
    expect(find.byKey(const ValueKey('mushaf_continue')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_2')));
    await tester.pumpAndSettle();
    expect(find.byType(SurahReaderScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsOneWidget);
    expect(find.byKey(const ValueKey('mushaf_text')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('mushaf_bigger')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    // بيفتكر آخر سورة
    expect(find.byKey(const ValueKey('mushaf_continue')), findsOneWidget);
  });

  testWidgets('الفاتحة مفيهاش بسملة زيادة، والتوبة مفيهاش بسملة', (tester) async {
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsNothing);
    final next = find.byKey(const ValueKey('mushaf_next'));
    await tester.scrollUntilVisible(next, 300, scrollable: find.byType(Scrollable).last);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsOneWidget);
  });

  testWidgets('سورة التوبة من غير بسملة', (tester) async {
    await openMushaf(tester, prefs: {'mushaf_last': 9});
    await tester.tap(find.byKey(const ValueKey('mushaf_continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('mushaf_bismillah')), findsNothing);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openMushaf(tester);
    await tester.tap(find.byKey(const ValueKey('mushaf_surah_1')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
