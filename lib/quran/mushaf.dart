import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'surahs.dart';

/// نص المصحف من assets/data/quran-uthmani.txt (Tanzil، الرسم العثماني).
/// الملف متنقول زي ما هو بالبايت: سطور التنبيه في أوله بتبدأ بـ #، وبعدها آية في كل سطر
/// بالترتيب من الفاتحة للناس. بنقسّمه على السور بعدد الآيات اللي في surahs.json.
class Mushaf {
  static const asset = 'assets/data/quran-uthmani.txt';
  static const totalAyahs = 6236;

  final List<List<String>> _surahs;
  Mushaf._(this._surahs);

  static Mushaf? _cache;

  /// آيات السورة n (من 1 لـ 114)
  List<String> ayat(int n) => _surahs[n - 1];

  /// البسملة زي ما هي مكتوبة في المصدر (أول آية في الفاتحة)، بتتعرض قبل كل سورة ماعدا الفاتحة والتوبة
  String get bismillah => _surahs[0][0];

  static Future<Mushaf> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    // الفهرس لازم يبقى متحمّل للشاشة حتى لو النص نفسه في الذاكرة
    final surahs = await SurahIndex.load(b);
    final existing = _cache;
    if (existing != null) return existing;
    final raw = await b.loadString(asset);
    return _cache = parse(raw, [for (final s in surahs) s.ayahs]);
  }

  /// بيرمي FormatException لو عدد الآيات مش مظبوط، عشان نص ناقص مايتعرضش أبدًا
  static Mushaf parse(String raw, List<int> counts) {
    final lines = <String>[];
    for (final line in raw.split('\n')) {
      final l = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
      if (l.isEmpty || l.startsWith('#')) continue;
      lines.add(l);
    }
    final total = counts.fold<int>(0, (a, b) => a + b);
    if (lines.length != total) throw FormatException('expected $total ayahs, got ${lines.length}');
    final out = <List<String>>[];
    var i = 0;
    for (final c in counts) {
      out.add(List.unmodifiable(lines.sublist(i, i + c)));
      i += c;
    }
    return Mushaf._(List.unmodifiable(out));
  }

  @visibleForTesting
  static void put(Mushaf? m) => _cache = m;
}

/// رقم بالأرقام العربية (١٢٣)
String arabicDigits(int n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}
