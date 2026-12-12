import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/content/content.dart';
import 'package:kashef_aldurar/content/content_remote.dart';
import 'package:kashef_aldurar/content/content_store.dart';
import 'package:kashef_aldurar/services/remote_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

// نصوص تجربة بس، مش نصوص شرعية: المحتوى الحقيقي بيتنقل من مصدره بـ tool/gen_content.py
const sampleBook = '''
{"source": "مصدر تجربة", "sections": [
 {"id": "1", "title": "الباب الأول", "items": [
   {"id": "1.1", "title": "عنوان", "text": "نَصٌّ أَوَّلُ لِلتَّجْرِبَةِ", "count": 3, "source": "مرجع ١"},
   {"text": "نص تاني"}
 ]},
 {"title": "الباب التاني", "items": [{"text": "إِجابة مُختلفة", "count": 0}]}
]}''';

const sampleAdhkar = '{"source": "س", "morning": [{"id": 1, "text": "أ", "count": 3}], "evening": []}';

int _ayahsBefore(int surah) {
  final j = jsonDecode(File('assets/data/surahs.json').readAsStringSync()) as Map<String, dynamic>;
  final list = (j['surahs'] as List).cast<Map<String, dynamic>>();
  final key = list.first.keys.firstWhere((k) => k.toLowerCase().contains('ayah') || k.toLowerCase().contains('count'));
  return list.take(surah - 1).fold(0, (a, s) => a + (s[key] as num).toInt());
}

void main() {
  group('تنضيف وقت العرض', () {
    test('حروف البسملة من خط المصحف بتتحوّل للبسملة بنصها من مصحف Tanzil، والأقواس لأقواس المصحف', () {
      final first = File('assets/data/quran-uthmani.txt')
          .readAsLinesSync()
          .firstWhere((l) => l.trim().isNotEmpty && !l.startsWith('#'));
      expect(basmala, first.split('|').last.trim());
      expect(cleanSourceGlyphs('\uFB51 \uFB52 \uFB53 {قُلْ}. \uFB51\uFB52\uFB53 {قُلْ}'),
          '$basmala \uFD3Fقُلْ\uFD3E. $basmala \uFD3Fقُلْ\uFD3E');
      expect(cleanSourceGlyphs('نص عادي'), 'نص عادي');
      final lines = File('assets/data/quran-uthmani.txt')
          .readAsLinesSync()
          .where((l) => l.trim().isNotEmpty && !l.startsWith('#'))
          .toList();
      expect(lines[_ayahsBefore(32)], alifLamMim);
      expect(cleanSourceGlyphs('يَقْرَأُ {الـ%ـم%}تَنْزِيلَ'), 'يَقْرَأُ \uFD3F$alifLamMim\uFD3Eتَنْزِيلَ');
    });

    test('رموز خط الوورد بتتكتب كلام، والحواشي كل واحدة في سطر', () {
      expect(cleanSourceGlyphs('يُعَوِّذُ الحَسَنَ وَالحُسَينَ ^ ((أُعِيذُكُمَا))'),
          'يُعَوِّذُ الحَسَنَ وَالحُسَينَ رضي الله عنهما ((أُعِيذُكُمَا))');
      expect(cleanSourceRef('كان \u00D7 إذا أراد. | () أبو داود، وحسّن ابن باز \u2018 إسناده، عائشة \u2019 قالت'),
          'كان صلى الله عليه وسلم إذا أراد.\nأبو داود، وحسّن ابن باز رحمه الله إسناده، عائشة رضي الله عنها قالت');
      expect(cleanSourceGlyphs('السَّائِلُ؟. \u202B\u202Cقُلْتُ'), 'السَّائِلُ؟. قُلْتُ');
      expect(cleanSourceRef('البخاري، 1/ 82،، برقم، 794، والترمذي، برقم ،3443، وأبو داود، برقم ، وابن ماجه'),
          'البخاري، 1/ 82، برقم 794، والترمذي، برقم 3443، وأبو داود، برقم ، وابن ماجه');
    });
  });


  group('قراءة الملفات', () {
    test('كتاب أبواب', () {
      final b = ContentRepo.parse('hisn', sampleBook);
      expect(b.source, 'مصدر تجربة');
      expect(b.sections.length, 2);
      expect(b.sections[0].items[0].count, 3);
      expect(b.sections[0].items[1].id, '1.2', reason: 'الرقم بيتعمل لوحده لو مش موجود');
      expect(b.sections[1].id, '2');
      expect(b.sections[1].items[0].count, 1, reason: 'تكرار صفر أو سالب = مرة واحدة');
      expect(b.isEmpty, isFalse);
      expect(b.item('1.1')?.title, 'عنوان');
    });

    test('ملف الأذكار: كل وقت كتاب لوحده', () {
      final m = ContentRepo.parse('morning', sampleAdhkar);
      final e = ContentRepo.parse('evening', sampleAdhkar);
      expect(m.allItems.single.id, '1');
      expect(m.allItems.single.count, 3);
      expect(e.isEmpty, isTrue);
    });

    test('الملفات الفاضية بتتقري من غير أخطاء', () {
      expect(ContentRepo.parse('nawawi', '{"source": "", "sections": []}').isEmpty, isTrue);
      expect(ContentRepo.parse('morning', '{"source": "", "morning": [], "evening": []}').isEmpty, isTrue);
    });

    test('النسخ والمشاركة فيهم المصدر', () {
      final i = ContentRepo.parse('hisn', sampleBook).item('1.1')!;
      expect(i.shareText, 'عنوان\nنَصٌّ أَوَّلُ لِلتَّجْرِبَةِ\n(مرجع ١)');
    });
  });

  group('البحث من غير تشكيل', () {
    test('شيل التشكيل وتوحيد الحروف', () {
      expect(normalizeArabic('نَصٌّ أَوَّلُ'), 'نص اول');
      expect(normalizeArabic('إِجابة مُختلفة'), 'اجابه مختلفه');
      expect(normalizeArabic('علـــى'), 'علي');
    });

    test('بيلاقي بالكلمة من غير تشكيل، وفي عناوين الأبواب', () {
      final b = ContentRepo.parse('hisn', sampleBook);
      expect(searchBook(b, 'للتجربه').map((h) => h.item.id), ['1.1']);
      expect(searchBook(b, 'أجابة').map((h) => h.item.id), ['2.1']);
      expect(searchBook(b, 'الباب الأول').length, 2);
      expect(searchBook(b, '  '), isEmpty);
      expect(searchBook(b, 'مش موجود'), isEmpty);
    });
  });

  group('المفضّلة والتقدّم', () {
    late SharedPreferences prefs;
    late DateTime now;
    late ContentStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      now = DateTime(2026, 12, 11, 8);
      store = ContentStore(prefs, now: () => now);
    });

    test('المفضّلة لكل كتاب لوحده', () async {
      await store.toggleFavorite('hisn', '1.1');
      expect(store.isFavorite('hisn', '1.1'), isTrue);
      expect(store.isFavorite('nawawi', '1.1'), isFalse);
      await store.toggleFavorite('hisn', '1.1');
      expect(store.favorites('hisn'), isEmpty);
    });

    test('العدّاد بيوقف عند الهدف وبيقول إمتى خلص', () async {
      expect(await store.tap('morning', '1', 3), isFalse);
      expect(await store.tap('morning', '1', 3), isFalse);
      expect(await store.tap('morning', '1', 3), isTrue);
      expect(await store.tap('morning', '1', 3), isFalse);
      expect(store.done('morning', '1'), 3);
      expect(store.done('evening', '1'), 0);
    });

    test('التقدّم بيتصفّر تاني يوم، واليوم القديم بيتمسح', () async {
      await store.tap('morning', '1', 3);
      now = DateTime(2026, 12, 12, 7);
      expect(store.done('morning', '1'), 0);
      await store.tap('morning', '2', 1);
      expect(prefs.getKeys().where((k) => k.startsWith('progress_morning_')).length, 1);
    });

    test('ابدأ من الأول', () async {
      await store.tap('morning', '1', 3);
      await store.resetToday('morning');
      expect(store.done('morning', '1'), 0);
    });

    test('تصفير باب واحد من حصن المسلم بيسيب باقي الأبواب', () async {
      await store.tap('hisn', '1.1', 3);
      await store.tap('hisn', '2.1', 1);
      await store.resetItems('hisn', ['1.1', '1.2']);
      expect(store.done('hisn', '1.1'), 0);
      expect(store.done('hisn', '2.1'), 1);
    });

    test('الحفظ والأبواب اللي خلصت', () async {
      await store.setMarked('nawawi', 'memorized', '3', true);
      await store.setMarked('nawawi', 'memorized', '3', true);
      expect(store.marked('nawawi', 'memorized'), {'3'});
      await store.setMarked('nawawi', 'memorized', '3', false);
      expect(store.isMarked('nawawi', 'memorized', '3'), isFalse);
    });
  });

  group('تعديلات لوحة التحكم', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    const panelAdhkar = '{"source": "س", "morning": [{"id": "a1", "text": "ذكر من اللوحة"}], "evening": []}';

    setUp(() {
      ContentRepo.clearOverrides();
      ContentRepo.clearCache();
    });
    tearDown(() {
      ContentRepo.clearOverrides();
      ContentRepo.clearCache();
    });

    test('النسخة الفاضية أو البايظة ماتتقبلش', () {
      expect(ContentRepo.validOverride('adhkar', panelAdhkar), isTrue);
      expect(ContentRepo.validOverride('adhkar', '{"morning": [], "evening": []}'), isFalse);
      expect(ContentRepo.validOverride('adhkar', 'مش json'), isFalse);
      expect(ContentRepo.validOverride('hisn', sampleBook), isTrue);
      expect(ContentRepo.validOverride('quran', sampleBook), isFalse, reason: 'ملف مش من ملفات المحتوى');
    });

    test('نسخة اللوحة بتتقري بدل ملف التطبيق', () async {
      ContentRepo.setOverride('adhkar', panelAdhkar);
      final m = await ContentRepo.load('morning');
      expect(m.allItems.single.text, 'ذكر من اللوحة');
      expect(m.allItems.single.id, 'a1');
    });

    test('بيجيب الملف بس لما رقمه يتغير، و0 بيرجّع نسخة التطبيق', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      final asked = <String>[];
      Future<String?> fetch(String f) async {
        asked.add(f);
        return f == 'adhkar' ? panelAdhkar : null;
      }

      await ContentRemote.sync(p, {'adhkar': 5}, fetch: fetch);
      expect(asked, ['adhkar']);
      expect((await ContentRepo.load('morning')).allItems.single.text, 'ذكر من اللوحة');

      asked.clear();
      await ContentRemote.sync(p, {'adhkar': 5}, fetch: fetch);
      expect(asked, isEmpty, reason: 'نفس الرقم: مفيش تحميل تاني');

      // الموبايل اتقفل واتفتح: النسخة المحفوظة بترجع من غير نت
      ContentRepo.clearOverrides();
      ContentRepo.clearCache();
      ContentRemote.load(p);
      expect((await ContentRepo.load('morning')).allItems.single.text, 'ذكر من اللوحة');

      await ContentRemote.sync(p, {'adhkar': 0}, fetch: fetch);
      expect(p.getString('content_override_adhkar'), isNull);
      expect(asked, isEmpty);
    });

    test('خطأ في التحميل بيسيب النسخة اللي عنده', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      await ContentRemote.sync(p, {'adhkar': 1}, fetch: (_) async => panelAdhkar);
      await ContentRemote.sync(p, {'adhkar': 2}, fetch: (_) async => throw Exception('مفيش نت'));
      await ContentRemote.sync(p, {'adhkar': 1, 'hisn': 2}, fetch: (_) async => '{"sections": []}');
      expect(p.getInt('content_override_v_adhkar'), 1, reason: 'هيحاول تاني المرة الجاية');
      expect(p.getString('content_override_hisn'), isNull, reason: 'ملف فاضي ماينفعش يمسح المحتوى');
      expect((await ContentRepo.load('morning')).allItems.single.text, 'ذكر من اللوحة');
    });

    test('أرقام التعديلات بتتقري من إعدادات اللوحة', () {
      final s = RemoteSettings.fromMap({'contentVersions': {'adhkar': 7, 'hisn': 'x'}});
      expect(s.contentVersions, {'adhkar': 7});
      expect(RemoteSettings.fromMap(s.toMap()).contentVersions, {'adhkar': 7});
      expect(const RemoteSettings().contentVersions, isEmpty);
    });
  });
}
