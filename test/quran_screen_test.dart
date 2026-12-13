import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/app_scope.dart';
import 'package:kashef_aldurar/quran/downloads_screen.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/quran_audio_screen.dart';
import 'package:kashef_aldurar/quran/recitation.dart';
import 'package:kashef_aldurar/quran/recitation_downloads.dart';
import 'package:kashef_aldurar/quran/surahs.dart';

import 'home_test.dart' show goBack, openFeature, pumpApp;
import 'mushaf_test.dart' show loadRealMushaf;

void main() {
  setUp(() => Recitation.instance.resetForTest());
  tearDown(() => Recitation.instance.resetForTest());

  Future<void> openQuran(WidgetTester tester, {Map<String, Object> prefs = const {}}) async {
    // المصحف (التبويب الأول) بيقرا ملف كبير: بنحطه جاهز عشان الاختبار مايستناهوش
    Mushaf.put(loadRealMushaf());
    addTearDown(() => Mushaf.put(null));
    await pumpApp(tester, prefs: prefs);
    // الفهرس ومكان الملفات (path_provider) بيردّوا بشكل غير متزامن حقيقي، فبنجهّزهم برّه
    // الوقت الوهمي بتاع الاختبار عشان مايستنوش للأبد.
    await tester.runAsync(() async {
      await SurahIndex.load();
      await RecitationDownloads.instance.ensureReady();
    });
    await openFeature(tester, 'quran');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('quran_tab_listen')));
    await tester.pumpAndSettle();
  }

  testWidgets('القرآن الكريم بيفتح بالسور والقارئ من غير نت', (tester) async {
    await openQuran(tester);
    expect(find.byType(QuranAudioScreen), findsOneWidget);
    expect(find.text('مشاري راشد العفاسي'), findsOneWidget);
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('7 آيات • مكية'), findsOneWidget);
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('286 آية • مدنية'), findsOneWidget);
    // آخر سورة موجودة في القائمة (ListView.builder)
    await tester.scrollUntilVisible(find.byKey(const ValueKey('surah_114')), 600,
        scrollable: find.descendant(of: find.byType(QuranAudioScreen), matching: find.byType(Scrollable)).first);
    expect(find.text('الناس'), findsOneWidget);
    await goBack(tester);
  });

  testWidgets('اختيار القارئ بيتحفظ', (tester) async {
    await openQuran(tester);
    await tester.tap(find.byKey(const ValueKey('quran_reciter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('reciter_husary')));
    await tester.pumpAndSettle();
    expect(find.text('محمود خليل الحصري'), findsOneWidget);
    final state = AppScope.of(tester.element(find.byType(QuranAudioScreen)));
    expect(state.prefs.getString('quran_reciter'), 'husary');
    await goBack(tester);
  });

  testWidgets('كمّل من آخر مكان بيظهر بالسورة والآية', (tester) async {
    await openQuran(tester, prefs: {'quran_last': 'husary|2|5'});
    expect(find.byKey(const ValueKey('quran_resume')), findsOneWidget);
    expect(find.text('البقرة • الآية 5 • محمود خليل الحصري'), findsOneWidget);
    await goBack(tester);
  });

  testWidgets('الضغط على سورة بيفتح المشغّل، ومن غير صوت بتظهر رسالة بدل ما يقع', (tester) async {
    await openQuran(tester);
    await tester.tap(find.byKey(const ValueKey('surah_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('now_playing')), findsOneWidget);
    expect(find.byKey(const ValueKey('quran_play_failed')), findsOneWidget);
    await Recitation.instance.stop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('now_playing')), findsNothing);
    await goBack(tester);
  });

  testWidgets('الوضع الغامق والخط الكبير (1.2) من غير ما الكلام يخرج برّه مكانه', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.2;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await openQuran(tester, prefs: {'quran_last': 'basit_mj|18|40'});
    expect(Theme.of(tester.element(find.byType(QuranAudioScreen))).brightness, Brightness.dark);
    expect(find.textContaining('الكهف • الآية 40 • عبد الباسط عبد الصمد (مجوّد)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('surah_2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('now_playing')), findsOneWidget);
    // أي كلام بيخرج برّه مكانه بيرمي خطأ overflow والاختبار بيقع لوحده
    expect(tester.takeException(), isNull);
    await Recitation.instance.stop();
    await tester.pumpAndSettle();
    await goBack(tester);
  });

  testWidgets('صفحة التحميلات بتفتح وفاضية في الأول', (tester) async {
    await openQuran(tester);
    await tester.tap(find.byKey(const ValueKey('quran_downloads')));
    await tester.pump();
    // حساب المساحة بيقرا الملفات من الديسك (IO حقيقي)، فبنديله وقت برّه الوقت الوهمي
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pumpAndSettle();
    expect(find.byType(RecitationDownloadsScreen), findsOneWidget);
    expect(find.textContaining('لم تحمّل أي سورة'), findsOneWidget);
    await goBack(tester);
    await goBack(tester);
  });
}
