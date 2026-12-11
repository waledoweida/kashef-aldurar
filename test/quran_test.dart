import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/l10n/strings.dart';
import 'package:kashef_aldurar/quran/recitation.dart';
import 'package:kashef_aldurar/quran/recitation_downloads.dart';
import 'package:kashef_aldurar/quran/reciters.dart';
import 'package:kashef_aldurar/quran/surahs.dart';
import 'package:kashef_aldurar/services/analytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());

  group('فهرس السور (assets/data/surahs.json)', () {
    test('114 سورة بالترتيب، ومجموع آياتها 6236', () {
      expect(surahs.length, 114);
      expect([for (final s in surahs) s.number], List.generate(114, (i) => i + 1));
      expect(surahs.fold<int>(0, (sum, s) => sum + s.ayahs), 6236);
    });

    test('مفيش اسم فاضي، وأرقام معروفة صح', () {
      for (final s in surahs) {
        expect(s.nameAr.trim(), isNotEmpty, reason: '${s.number}');
        expect(s.nameEn.trim(), isNotEmpty, reason: '${s.number}');
        expect(s.meaning.trim(), isNotEmpty, reason: '${s.number}');
        expect(s.ayahs, greaterThan(0), reason: '${s.number}');
      }
      expect((surahs[0].nameAr, surahs[0].ayahs, surahs[0].meccan), ('الفاتحة', 7, true));
      expect((surahs[1].nameAr, surahs[1].ayahs, surahs[1].meccan), ('البقرة', 286, false));
      expect((surahs[113].nameAr, surahs[113].ayahs), ('الناس', 6));
    });

    test('البسملة قبل كل السور ماعدا الفاتحة والتوبة', () {
      final without = [
        for (final s in surahs)
          if (!s.bismillahBefore) s.number
      ];
      expect(without, [1, 9]);
    });
  });

  group('قائمة التشغيل والروابط', () {
    test('الفاتحة من غير بسملة زيادة (البسملة آية فيها)', () {
      final p = surahPlaylist(1, 7, bismillahBefore: false);
      expect(p.length, 7);
      expect(p.first, const AyahRef(1, 1));
      expect(p.last, const AyahRef(1, 7));
    });

    test('البقرة: البسملة الأول (ملف الفاتحة 1:1) وبعدها 286 آية', () {
      final p = surahPlaylist(2, 286, bismillahBefore: true);
      expect(p.length, 287);
      expect(p.first.bismillah, isTrue);
      expect((p.first.fileSurah, p.first.fileAyah), (1, 1));
      expect(p[1], const AyahRef(2, 1));
      expect(p.last, const AyahRef(2, 286));
    });

    test('التوبة من غير بسملة', () {
      final p = surahPlaylist(9, 129, bismillahBefore: false);
      expect(p.length, 129);
      expect(p.any((a) => a.bismillah), isFalse);
    });

    test('رابط EveryAyah: السورة 3 خانات والآية 3 خانات', () {
      final r = reciterById('alafasy');
      expect(ayahUrl(r, 1, 1), 'https://everyayah.com/data/Alafasy_128kbps/001001.mp3');
      expect(ayahUrl(r, 114, 6), 'https://everyayah.com/data/Alafasy_128kbps/114006.mp3');
      expect(ayahFileName(2, 255), '002255.mp3');
    });
  });

  group('القرّاء', () {
    test('12 قارئ من غير تكرار، والرقم ينفع اسم عدّاد', () {
      expect(reciters.length, 12);
      expect(reciters.map((r) => r.id).toSet().length, 12);
      expect(reciters.map((r) => r.folder).toSet().length, 12);
      final counters = <String>{};
      for (final r in reciters) {
        expect(RegExp(r'^[a-z_]+$').hasMatch(r.id), isTrue, reason: r.id);
        expect(r.nameAr.trim(), isNotEmpty);
        expect(r.nameEn.trim(), isNotEmpty);
        // اسم العدّاد بيتقص عند 30 حرف: لو اتنين اتقصّوا لنفس الاسم لوحة التحكم هتخلطهم
        final key = Analytics.clean('quran_audio_reciter_${r.id}');
        expect(key, 'quran_audio_reciter_${r.id}', reason: 'اسم العدّاد اتقص: ${r.id}');
        counters.add(key);
      }
      expect(counters.length, 12);
    });

    test('قارئ مش معروف يرجع للأول', () {
      expect(reciterById('nobody').id, reciters.first.id);
      expect(reciterById(null).id, reciters.first.id);
    });
  });

  group('آخر مكان وعدد الآيات', () {
    test('آخر مكان بيتحفظ ويرجع زي ما هو، والقيم البايظة بتتجاهل', () {
      const l = LastListen('husary', 18, 10);
      final back = LastListen.decode(l.encode())!;
      expect((back.reciterId, back.surah, back.index), ('husary', 18, 10));
      expect(LastListen.decode(null), isNull);
      expect(LastListen.decode('x|200|1'), isNull);
      expect(LastListen.decode('x|2|-1'), isNull);
      expect(LastListen.decode('garbage'), isNull);
    });

    test('«7 آيات» و«286 آية» بالعربي، و«1 ayah» و«7 ayahs» بالإنجليزي', () {
      S.lang = 'ar';
      expect(S.ayahCount(7), '7 آيات');
      expect(S.ayahCount(10), '10 آيات');
      expect(S.ayahCount(11), '11 آية');
      expect(S.ayahCount(286), '286 آية');
      S.lang = 'en';
      expect(S.ayahCount(1), '1 ayah');
      expect(S.ayahCount(7), '7 ayahs');
      S.lang = 'ar';
    });
  });

  group('تحميل التلاوات', () {
    late Directory tmp;
    final fatiha = surahs[0];
    final ikhlas = surahs[111];
    final r = reciterById('husary');

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      tmp = Directory.systemTemp.createTempSync('kashef_dl_');
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    Future<void> idle(RecitationDownloads dl) async {
      for (var i = 0; i < 500 && dl.busy; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('السورة بتتحمّل آية آية، وبعدها بتشتغل من الموبايل', () async {
      final fetched = <String>[];
      final dl = RecitationDownloads(
        rootDir: () async => tmp,
        fetch: (url, target) async {
          fetched.add(url.pathSegments.last);
          await target.parent.create(recursive: true);
          await target.writeAsBytes(List.filled(2048, 1));
        },
      );
      await dl.ensureReady();
      expect(dl.status(r, ikhlas).done, 0);
      expect(dl.sourceFor(r, const AyahRef(112, 1)), startsWith('https://everyayah.com/'));

      await dl.enqueue(r, ikhlas);
      await idle(dl);

      final st = dl.status(r, ikhlas);
      expect((st.done, st.total, st.complete), (4, 4, true));
      // الإخلاص ليها بسملة، فملف الفاتحة 1:1 بيتحمّل معاها
      expect(fetched.toSet(), {'001001.mp3', '112001.mp3', '112002.mp3', '112003.mp3', '112004.mp3'});
      expect(dl.sourceFor(r, const AyahRef(112, 2)), '${tmp.path}/${r.folder}/112002.mp3');
      expect(dl.sourceFor(r, const AyahRef(112, 0, bismillah: true)), '${tmp.path}/${r.folder}/001001.mp3');
      expect(dl.completeSurahs(r, surahs).map((s) => s.number), [112]);
      expect(await dl.usedBytes(r), 5 * 2048);
      // قارئ تاني مالوش دعوة بالتحميل ده
      expect(dl.status(reciterById('alafasy'), ikhlas).done, 0);

      await dl.deleteSurah(r, ikhlas);
      expect(dl.status(r, ikhlas).done, 0);
    });

    test('من غير نت: التحميل بيقف، واللي اتحمّل بيفضل محفوظ', () async {
      var calls = 0;
      final dl = RecitationDownloads(
        rootDir: () async => tmp,
        retryDelay: Duration.zero,
        fetch: (url, target) async {
          calls++;
          // أول 3 آيات تنزل، وبعدها النت يقطع
          if (url.pathSegments.last.compareTo('001003.mp3') > 0) throw const SocketException('offline');
          await target.parent.create(recursive: true);
          await target.writeAsBytes(List.filled(2048, 1));
        },
      );
      await dl.enqueue(r, fatiha);
      await dl.enqueue(r, ikhlas);
      await idle(dl);

      expect(dl.offline, isTrue);
      expect(dl.status(r, fatiha).done, 3);
      expect(dl.status(r, fatiha).complete, isFalse);
      // الطابور اتمسح: الإخلاص ماتحمّلتش ومحدش فضل يحاول
      expect(dl.isQueued(r, 112), isFalse);
      expect(calls, lessThan(30));
    });

    test('من غير مكان للملفات (زي الاختبارات): مفيش تحميل وكل حاجة من النت', () async {
      final dl = RecitationDownloads(rootDir: () async => throw const FileSystemException('no dir'));
      await dl.enqueue(r, fatiha);
      expect(dl.rootDir, isNull);
      expect(dl.busy, isFalse);
      expect(dl.sourceFor(r, const AyahRef(1, 1)), ayahUrl(r, 1, 1));
    });
  });
}
