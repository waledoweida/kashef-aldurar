import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// المحتوى الشرعي (الأذكار، وحصن المسلم، والأربعون النووية، وفضائل الأعمال، والدين الإسلامي)
/// كله بنفس الشكل: كتاب ← أبواب ← عناصر، ولكل عنصر نص ومصدره.
///
/// النصوص نفسها مش مكتوبة في الكود: بتتنقل بالحرف والتشكيل من مصدر معروف إلى
/// `assets/data/<id>.json` بـ tool/gen_content.py، ويتكتب المصدر في assets/data/SOURCES.md.
/// لو الملف لسه فاضي، الشاشة بتقول إن المحتوى بيتجهّز بدل ما تعرض حاجة من الذاكرة.
class ContentItem {
  final String id;
  final String text;

  /// عدد مرات التكرار (للأذكار). 1 = مرة واحدة ومفيش عدّاد.
  final int count;

  /// التخريج زي «رواه مسلم»
  final String source;

  /// عنوان قصير لو العنصر ليه عنوان (زي عنوان الحديث أو الدرس)
  final String title;

  /// الفضل أو الشرح المختصر، من نفس المصدر
  final String virtue;
  final String explanation;

  const ContentItem({
    required this.id,
    required this.text,
    this.count = 1,
    this.source = '',
    this.title = '',
    this.virtue = '',
    this.explanation = '',
  });

  factory ContentItem.fromJson(Map<String, dynamic> j, String fallbackId) => ContentItem(
        id: '${j['id'] ?? fallbackId}',
        text: '${j['text'] ?? ''}',
        count: (j['count'] is num && (j['count'] as num) > 0) ? (j['count'] as num).toInt() : 1,
        source: '${j['source'] ?? ''}',
        title: '${j['title'] ?? ''}',
        virtue: '${j['virtue'] ?? ''}',
        explanation: '${j['explanation'] ?? ''}',
      );

  /// النص اللي بيتنسخ أو يتشارك: النص ومصدره، عشان مايتنقلش من غير تخريج
  String get shareText {
    final b = StringBuffer();
    if (title.isNotEmpty) b.writeln(title);
    b.write(text);
    if (source.isNotEmpty) b.write('\n($source)');
    return b.toString();
  }
}

class ContentSection {
  final String id;
  final String title;
  final List<ContentItem> items;
  const ContentSection({required this.id, required this.title, required this.items});

  factory ContentSection.fromJson(Map<String, dynamic> j, String fallbackId) {
    final id = '${j['id'] ?? fallbackId}';
    final raw = (j['items'] as List?) ?? const [];
    return ContentSection(
      id: id,
      title: '${j['title'] ?? ''}',
      items: [
        for (var i = 0; i < raw.length; i++) ContentItem.fromJson((raw[i] as Map).cast<String, dynamic>(), '$id.${i + 1}'),
      ],
    );
  }
}

class ContentBook {
  final String id;

  /// اسم المصدر اللي اتنقل منه الكتاب (بيظهر تحت في الشاشة)
  final String source;
  final List<ContentSection> sections;
  const ContentBook({required this.id, this.source = '', this.sections = const []});

  bool get isEmpty => sections.every((s) => s.items.isEmpty);
  Iterable<ContentItem> get allItems => sections.expand((s) => s.items);

  ContentItem? item(String id) {
    for (final i in allItems) {
      if (i.id == id) return i;
    }
    return null;
  }

  /// `{"source": "...", "sections": [{"id", "title", "items": [...]}]}`
  factory ContentBook.fromJson(String id, Map<String, dynamic> j) {
    final raw = (j['sections'] as List?) ?? const [];
    return ContentBook(
      id: id,
      source: '${j['source'] ?? ''}',
      sections: [
        for (var i = 0; i < raw.length; i++) ContentSection.fromJson((raw[i] as Map).cast<String, dynamic>(), '${i + 1}'),
      ],
    );
  }

  /// adhkar.json: `{"source": "...", "morning": [...], "evening": [...]}` (شكل ROADMAP.md).
  /// كل وقت بيبقى كتاب بباب واحد عشان نفس الشاشات تشتغل عليه.
  factory ContentBook.adhkar(String kind, Map<String, dynamic> j) {
    final raw = (j[kind] as List?) ?? const [];
    return ContentBook(id: kind, source: '${j['source'] ?? ''}', sections: [
      ContentSection(id: kind, title: '', items: [
        for (var i = 0; i < raw.length; i++) ContentItem.fromJson((raw[i] as Map).cast<String, dynamic>(), '${i + 1}'),
      ]),
    ]);
  }
}

/// بتقرا الكتب من الأصول مرة واحدة وتخزّنها في الذاكرة
class ContentRepo {
  /// كل ميزة ← اسم الملف في assets/data
  static const files = {
    'morning': 'adhkar',
    'evening': 'adhkar',
    'hisn': 'hisn',
    'nawawi': 'nawawi',
  };

  static final _cache = <String, ContentBook>{};

  /// نسخة الملف اللي اتعدّلت من لوحة التحكم (lib/content/content_remote.dart)، لو فيه.
  /// لو موجودة وسليمة بتتقري بدل الملف اللي جوه التطبيق.
  static final _overrides = <String, String>{};

  static ContentBook? cached(String id) => _cache[id];
  static void clearCache() => _cache.clear();

  @visibleForTesting
  static void put(ContentBook book) => _cache[book.id] = book;

  /// بيحط (أو بيشيل لو null) نسخة اللوحة لملف، وبيمسح الكتب اللي بتتقري منه من الذاكرة
  static void setOverride(String file, String? raw) {
    if (raw == null) {
      _overrides.remove(file);
    } else {
      _overrides[file] = raw;
    }
    _cache.removeWhere((id, _) => files[id] == file);
  }

  @visibleForTesting
  static void clearOverrides() => _overrides.clear();

  /// نسخة اللوحة تتقبل لو بتتقري من غير أخطاء وفيها عنصر واحد على الأقل في أي كتاب من كتب الملف
  static bool validOverride(String file, String raw) {
    try {
      final ids = [for (final e in files.entries) if (e.value == file) e.key];
      return ids.isNotEmpty && ids.any((id) => !parse(id, raw).isEmpty);
    } catch (_) {
      return false;
    }
  }

  static Future<ContentBook> load(String id) async {
    final hit = _cache[id];
    if (hit != null) return hit;
    final file = files[id];
    if (file == null) throw ArgumentError('unknown book $id');
    final override = _overrides[file];
    if (override != null) {
      try {
        return _cache[id] = parse(id, override);
      } catch (_) {
        // نسخة بايظة: نرجع للملف اللي جوه التطبيق
      }
    }
    final raw = await rootBundle.loadString('assets/data/$file.json');
    return _cache[id] = parse(id, raw);
  }

  static ContentBook parse(String id, String raw) {
    final j = (jsonDecode(raw) as Map).cast<String, dynamic>();
    return files[id] == 'adhkar' ? ContentBook.adhkar(id, j) : ContentBook.fromJson(id, j);
  }
}

/// للبحث: بنشيل التشكيل والتطويل، ونوحّد أشكال الألف والياء والتاء المربوطة،
/// عشان «الحمد لله» تلاقي «الحَمْدُ لِلَّهِ».
String normalizeArabic(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    // التشكيل (064B–065F)، والألف الخنجرية (0670)، وعلامات المصحف (06D6–06ED)، والتطويل (0640)
    if ((r >= 0x064B && r <= 0x065F) || r == 0x0670 || (r >= 0x06D6 && r <= 0x06ED) || r == 0x0640) continue;
    switch (r) {
      case 0x0622: // آ
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0671: // ٱ
        b.writeCharCode(0x0627);
      case 0x0649: // ى
        b.writeCharCode(0x064A);
      case 0x0629: // ة
        b.writeCharCode(0x0647);
      default:
        b.writeCharCode(r);
    }
  }
  return b.toString().toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// نتيجة بحث: العنصر والباب اللي فيه
class ContentHit {
  final ContentSection section;
  final ContentItem item;
  const ContentHit(this.section, this.item);
}

List<ContentHit> searchBook(ContentBook book, String query) {
  final q = normalizeArabic(query);
  if (q.isEmpty) return const [];
  return [
    for (final s in book.sections)
      for (final i in s.items)
        if (normalizeArabic('${s.title} ${i.title} ${i.text}').contains(q)) ContentHit(s, i),
  ];
}
