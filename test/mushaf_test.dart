import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/surahs.dart';

/// بيقرا ملف المصحف الحقيقي من الأصول (من غير rootBundle عشان الحجم)
Mushaf loadRealMushaf() {
  final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());
  return Mushaf.parse(File(Mushaf.asset).readAsStringSync(), [for (final s in surahs) s.ayahs],
      pagesJson: File(Mushaf.pagesAsset).readAsStringSync());
}

void main() {
  test('الملف هو نسخة تنزيل زي ما هي بالتنبيه بتاعها', () {
    final raw = File(Mushaf.asset).readAsStringSync();
    expect(raw, contains('Tanzil Quran Text (Uthmani'));
    expect(raw, contains('CHANGING IT IS NOT ALLOWED'));
  });

  test('عدد آيات كل سورة مطابق للفهرس، والمجموع 6236', () {
    final m = loadRealMushaf();
    final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());
    var total = 0;
    for (final s in surahs) {
      expect(m.ayat(s.number).length, s.ayahs, reason: 'surah ${s.number}');
      expect(m.ayat(s.number).every((a) => a.trim().isNotEmpty), isTrue);
      total += s.ayahs;
    }
    expect(total, Mushaf.totalAyahs);
    // البسملة هي أول آية في الفاتحة زي ما هي في المصدر
    expect(m.bismillah, m.ayat(1).first);
  });

  test('ملف ناقص آية بيترفض', () {
    final lines = const LineSplitter().convert(File(Mushaf.asset).readAsStringSync());
    final cut = lines.sublist(0, lines.length - 1).join('\n');
    final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());
    expect(() => Mushaf.parse(cut, [for (final s in surahs) s.ayahs]), throwsFormatException);
  });

  test('الأرقام العربي', () {
    expect(arabicDigits(286), '٢٨٦');
    expect(arabicDigits(7), '٧');
  });

  test('604 صفحة بترقيم مصحف المدينة، وكل آية في صفحة واحدة بالظبط', () {
    final m = loadRealMushaf();
    var count = 0;
    var last = (0, 0);
    for (var p = 1; p <= Mushaf.pageCount; p++) {
      final ayat = m.page(p);
      expect(ayat, isNotEmpty, reason: 'page $p');
      for (final a in ayat) {
        // بالترتيب ومن غير تكرار
        expect(a.surah > last.$1 || (a.surah == last.$1 && a.ayah == last.$2 + 1), isTrue, reason: '$p ${a.surah}:${a.ayah}');
        expect(a.text, m.ayat(a.surah)[a.ayah - 1]);
        expect(m.pageOf(a.surah, a.ayah), p);
        last = (a.surah, a.ayah);
        count++;
      }
    }
    expect(count, Mushaf.totalAyahs);
    // أماكن معروفة في مصحف المدينة
    expect(m.page(1).first.surah, 1);
    expect(m.page(1).length, 7);
    expect(m.pageOf(2, 1), 2);
    expect(m.pageOf(18, 1), 293);
    expect(m.pageOf(36, 1), 440);
    expect(m.pageOf(67, 1), 562);
    expect(m.pageOf(114, 6), 604);
    expect(m.juzOfPage(1), 1);
    expect(m.juzOfPage(22), 2);
    expect(m.juzOfPage(604), 30);
  });

  test('ملف صفحات ناقص بيترفض', () {
    final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());
    final pages = jsonDecode(File(Mushaf.pagesAsset).readAsStringSync()) as Map<String, dynamic>;
    (pages['pages'] as List).removeLast();
    expect(
        () => Mushaf.parse(File(Mushaf.asset).readAsStringSync(), [for (final s in surahs) s.ayahs],
            pagesJson: jsonEncode(pages)),
        throwsFormatException);
  });
}
