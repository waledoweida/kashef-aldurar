import 'dart:convert';

import 'package:flutter/services.dart';

import '../l10n/strings.dart';

/// سورة من فهرس assets/data/surahs.json (متولّد من Tanzil بـ tool/gen_surahs.py)
class Surah {
  final int number;
  final String nameAr;
  final String nameEn;
  final String meaning;
  final int ayahs;
  final bool meccan;

  const Surah({
    required this.number,
    required this.nameAr,
    required this.nameEn,
    required this.meaning,
    required this.ayahs,
    required this.meccan,
  });

  factory Surah.fromJson(Map<String, dynamic> j) => Surah(
        number: j['n'] as int,
        nameAr: j['ar'] as String,
        nameEn: j['en'] as String,
        meaning: j['meaning'] as String,
        ayahs: j['ayahs'] as int,
        meccan: j['type'] == 'meccan',
      );

  String get name => S.isAr ? nameAr : nameEn;

  /// البسملة بتتقري قبل أول كل سورة ماعدا الفاتحة (البسملة فيها آية) والتوبة
  bool get bismillahBefore => number != 1 && number != 9;
}

/// الفهرس بيتقري من الأصول مرة واحدة ويفضل في الذاكرة، عشان الشاشة ماتعيدش قراية الملف مع كل بناء
class SurahIndex {
  static const asset = 'assets/data/surahs.json';
  static const count = 114;
  static List<Surah>? _cache;

  /// null لحد ما load() تخلص
  static List<Surah>? get cached => _cache;

  static Future<List<Surah>> load([AssetBundle? bundle]) async {
    final existing = _cache;
    if (existing != null) return existing;
    final raw = await (bundle ?? rootBundle).loadString(asset);
    return _cache = parse(raw);
  }

  static List<Surah> parse(String raw) {
    final list = (jsonDecode(raw) as Map<String, dynamic>)['surahs'] as List;
    return [for (final s in list) Surah.fromJson((s as Map).cast<String, dynamic>())];
  }

  static Surah? byNumber(int n) {
    final all = _cache;
    if (all == null || n < 1 || n > all.length) return null;
    return all[n - 1];
  }
}
