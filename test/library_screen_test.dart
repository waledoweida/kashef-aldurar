import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/library/library.dart';
import 'package:kashef_aldurar/library/library_screen.dart';

import 'home_test.dart' show pumpApp, openFeature;
import 'library_test.dart' show sampleLibrary;

Future<void> openLibrary(WidgetTester tester, {String? catalog, Map<String, Object> prefs = const {}}) async {
  LibraryRepo.fetcher = () async => catalog;
  LibraryFiles.cachedOverride ??= (_) async => null;
  addTearDown(() {
    LibraryRepo.fetcher = null;
    LibraryFiles.cachedOverride = null;
  });
  await pumpApp(tester, prefs: prefs);
  await openFeature(tester, 'library');
  await tester.pumpAndSettle();
  expect(find.byType(LibraryScreen), findsOneWidget);
}

void main() {
  testWidgets('المكتبة فاضية: رسالة إنها بتتجهّز', (tester) async {
    await openLibrary(tester, catalog: '{"books": []}');
    expect(find.byKey(const ValueKey('lib_empty')), findsOneWidget);
  });

  testWidgets('الكتب والأقسام والمفضلة والبحث', (tester) async {
    await openLibrary(tester, catalog: sampleLibrary);
    expect(find.byKey(const ValueKey('book_a')), findsOneWidget);
    expect(find.byKey(const ValueKey('lib_dl_a')), findsOneWidget);
    expect(find.text('2.5 MB', findRichText: true), findsNothing); // الحجم جوه سطر واحد مع الكاتب
    expect(find.textContaining('2.5 MB'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('lib_cat_قسم ب')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book_a')), findsNothing);
    expect(find.byKey(const ValueKey('book_b')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lib_cat_all')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lib_fav_c')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('lib_fav_filter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book_c')), findsOneWidget);
    expect(find.byKey(const ValueKey('book_a')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('lib_fav_filter')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lib_search_toggle')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('lib_search')), 'تالت');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('book_c')), findsOneWidget);
    expect(find.byKey(const ValueKey('book_b')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('lib_search')), 'مفيش حاجة كده');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lib_no_results')), findsOneWidget);
  });

  testWidgets('علامة «قريته» بتتحفظ', (tester) async {
    await openLibrary(tester, catalog: sampleLibrary);
    await tester.tap(find.byKey(const ValueKey('lib_read_a')));
    await tester.pumpAndSettle();
    expect(tester.widget<FilterChip>(find.byKey(const ValueKey('lib_read_a'))).selected, isTrue);
  });

  testWidgets('كتاب نصي محمّل بيتفتح جوه التطبيق', (tester) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('lib_test'));
    final file = File('${dir!.path}/b.txt');
    await tester.runAsync(() => file.writeAsString('سطر تجربة\n' * 200));
    addTearDown(() => dir.deleteSync(recursive: true));
    LibraryFiles.cachedOverride = (path) async => path.endsWith('b.txt') ? file : null;
    await openLibrary(tester, catalog: sampleLibrary);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lib_open_b')), findsOneWidget);
    expect(find.byKey(const ValueKey('lib_dl_a')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('lib_open_b')));
    // مش pumpAndSettle: علامة التحميل بتلف لحد ما الملف يتقري
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 40 && find.byKey(const ValueKey('reader_text')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('reader_text')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('reader_bigger')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('الوضع الليلي وتكبير الخط 1.2', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openLibrary(tester, catalog: sampleLibrary);
    expect(find.byKey(const ValueKey('book_a')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
