import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'surahs.dart';

/// آية في صفحة من صفحات المصحف
class PageAyah {
  final int surah;
  final int ayah;
  final String text;
  const PageAyah(this.surah, this.ayah, this.text);
}

/// نص المصحف من assets/data/quran-uthmani.txt (Tanzil، الرسم العثماني).
/// الملف متنقول زي ما هو بالبايت: سطور التنبيه في أوله بتبدأ بـ #، وبعدها آية في كل سطر
/// بالترتيب من الفاتحة للناس. بنقسّمه على السور بعدد الآيات اللي في surahs.json.
/// والصفحات (604 صفحة بترقيم مصحف المدينة) والأجزاء من assets/data/pages.json (Tanzil برضه).
class Mushaf {
  static const asset = 'assets/data/quran-uthmani.txt';
  static const pagesAsset = 'assets/data/pages.json';
  static const totalAyahs = 6236;
  static const pageCount = 604;

  final List<List<String>> _surahs;

  /// رقم أول آية في كل سورة لو الآيات متعدّة من 0 للآخر
  final List<int> _offsets;

  /// أول آية في كل صفحة وكل جزء (بالترقيم المتسلسل)
  final List<int> _pageStarts;
  final List<int> _juzStarts;

  Mushaf._(this._surahs, this._offsets, this._pageStarts, this._juzStarts);

  static Mushaf? _cache;

  /// آيات السورة n (من 1 لـ 114)
  List<String> ayat(int n) => _surahs[n - 1];

  /// البسملة زي ما هي مكتوبة في المصدر (أول آية في الفاتحة)، بتتعرض قبل كل سورة ماعدا الفاتحة والتوبة
  String get bismillah => _surahs[0][0];

  int _global(int surah, int ayah) => _offsets[surah - 1] + ayah - 1;

  /// آخر بداية (صفحة أو جزء) قبل الآية دي أو عندها: رقمها من 1
  static int _find(List<int> starts, int g) {
    var lo = 0, hi = starts.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (starts[mid] <= g) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo + 1;
  }

  /// رقم الصفحة (1..604) اللي فيها الآية دي
  int pageOf(int surah, int ayah) => _find(_pageStarts, _global(surah, ayah));

  /// رقم الجزء (1..30) اللي بتبدأ فيه الصفحة
  int juzOfPage(int page) => _find(_juzStarts, _pageStarts[page - 1]);

  /// آيات الصفحة p (من 1 لـ 604) بالترتيب
  List<PageAyah> page(int p) {
    final from = _pageStarts[p - 1];
    final to = p < _pageStarts.length ? _pageStarts[p] : totalAyahs;
    var s = _find(_offsets, from);
    final out = <PageAyah>[];
    for (var g = from; g < to; g++) {
      while (s < _offsets.length && _offsets[s] <= g) {
        s++;
      }
      out.add(PageAyah(s, g - _offsets[s - 1] + 1, _surahs[s - 1][g - _offsets[s - 1]]));
    }
    return out;
  }

  static Future<Mushaf> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    // الفهرس لازم يبقى متحمّل للشاشة حتى لو النص نفسه في الذاكرة
    final surahs = await SurahIndex.load(b);
    final existing = _cache;
    if (existing != null) return existing;
    final raw = await b.loadString(asset);
    final pages = await b.loadString(pagesAsset);
    return _cache = parse(raw, [for (final s in surahs) s.ayahs], pagesJson: pages);
  }

  /// بيرمي FormatException لو عدد الآيات أو الصفحات مش مظبوط، عشان نص ناقص مايتعرضش أبدًا
  static Mushaf parse(String raw, List<int> counts, {String? pagesJson}) {
    final lines = <String>[];
    for (final line in raw.split('\n')) {
      final l = line.endsWith('\r') ? line.substring(0, line.length - 1) : line;
      if (l.isEmpty || l.startsWith('#')) continue;
      lines.add(l);
    }
    final total = counts.fold<int>(0, (a, b) => a + b);
    if (lines.length != total) throw FormatException('expected $total ayahs, got ${lines.length}');
    final out = <List<String>>[];
    final offsets = <int>[];
    var i = 0;
    for (final c in counts) {
      offsets.add(i);
      out.add(List.unmodifiable(lines.sublist(i, i + c)));
      i += c;
    }
    List<int> starts(Object? list, int expected) {
      if (list is! List || list.length != expected) throw FormatException('expected $expected starts');
      final r = <int>[];
      for (final e in list) {
        if (e is! List || e.length != 2 || e[0] is! int || e[1] is! int) throw const FormatException('bad start');
        final s = e[0] as int, a = e[1] as int;
        if (s < 1 || s > counts.length || a < 1 || a > counts[s - 1]) throw FormatException('bad start $s:$a');
        final g = offsets[s - 1] + a - 1;
        if (r.isNotEmpty && g <= r.last) throw const FormatException('starts out of order');
        r.add(g);
      }
      if (r.first != 0) throw const FormatException('first start must be 1:1');
      return List.unmodifiable(r);
    }

    final meta = pagesJson == null ? null : jsonDecode(pagesJson);
    final pages = meta is Map ? starts(meta['pages'], pageCount) : const <int>[0];
    final juzs = meta is Map ? starts(meta['juzs'], 30) : const <int>[0];
    return Mushaf._(List.unmodifiable(out), List.unmodifiable(offsets), pages, juzs);
  }

  @visibleForTesting
  static void put(Mushaf? m) => _cache = m;
}

/// رقم بالأرقام العربية (١٢٣)
String arabicDigits(int n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}
