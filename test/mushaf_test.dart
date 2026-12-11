import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/quran/mushaf.dart';
import 'package:kashef_aldurar/quran/surahs.dart';

/// بيقرا ملف المصحف الحقيقي من الأصول (من غير rootBundle عشان الحجم)
Mushaf loadRealMushaf() {
  final surahs = SurahIndex.parse(File('assets/data/surahs.json').readAsStringSync());
  return Mushaf.parse(File(Mushaf.asset).readAsStringSync(), [for (final s in surahs) s.ayahs]);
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
}
