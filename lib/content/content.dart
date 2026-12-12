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
        text: cleanSourceGlyphs('${j['text'] ?? ''}'),
        count: (j['count'] is num && (j['count'] as num) > 0) ? (j['count'] as num).toInt() : 1,
        source: cleanSourceRef('${j['source'] ?? ''}'),
        title: '${j['title'] ?? ''}',
        virtue: '${j['virtue'] ?? ''}',
        explanation: '${j['explanation'] ?? ''}',
      );

  /// الكتاب بيكتب صيغة المساء في الحاشية («وإذا أمسى قال: ...»)، فبنطلّعها من التخريج عشان تظهر
  /// واضحة في أذكار المساء، بنفس كلام الكتاب.
  static const _eveningLead = 'وإذا أمسى قال:';

  List<String> get eveningWording => [
        for (final l in source.split('\n'))
          if (l.trim().startsWith(_eveningLead)) l.trim().substring(_eveningLead.length).trim(),
      ];

  /// التخريج من غير سطور صيغة المساء
  String get reference => source.split('\n').where((l) => !l.trim().startsWith(_eveningLead)).join('\n').trim();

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

/// تنضيف وقت العرض بس (الملف نفسه زي ما هو). نسخة وورد من حصن المسلم كانت كاتبة شوية كلمات بخطوط رموز
/// خاصة، ومن غير الخطوط دي بتظهر حروف ملهاش معنى. اتراجع كل واحد على النسخة المطبوعة من الكتاب:
/// - البسملة قبل كل سورة: تلات حروف من خط مصحف (U+FB51..U+FB53) بتظهر «ٱ ب ب». مكانها البسملة بنصها
///   من مصحف Tanzil (أول سطر في quran-uthmani.txt).
/// - «{الـ%ـم%}» قبل «تنزيل السجدة»: مكانها «الٓمٓ» من Tanzil (أول آية في سورة السجدة).
/// - رموز خط AGA Arabesque: × صلى الله عليه وسلم، ^ رضي الله عنهما، ’ رضي الله عنها، ‘ رحمه الله.
/// - الأقواس {} حوالين الآيات بتتعرض بأقواس المصحف ﴿﴾، وعلامات اتجاه الكتابة المستخبية بتتشال.
String cleanSourceGlyphs(String s) {
  var out = _cleanCommon(s);
  if (out.contains(_quranGlyphs)) out = out.replaceAll(_quranGlyphRun, '$basmala ');
  if (out.contains('%')) out = out.replaceAll('الـ%ـم%', alifLamMim);
  if (out.contains('{')) out = out.replaceAll('{', '\uFD3F').replaceAll('}', '\uFD3E');
  return out;
}

/// التخريج: نفس رموز الخط، والحواشي اللي ورا بعض (كانت مفصولة بـ « | () ») كل واحدة في سطر
/// وفاصلة زيادة في النسخة («برقم، 794» و«1/ 82،،») بتتشال.
String cleanSourceRef(String s) => _cleanCommon(s)
    .replaceAll(RegExp(r'\s*\|\s*\(\)\s*'), '\n')
    .replaceAll(RegExp(r'برقم\s*،\s*(?=\d)'), 'برقم ')
    .replaceAll('،،', '،')
    .trim();

String _cleanCommon(String s) {
  if (!s.contains(_symbolFont)) return s;
  return s
      .replaceAll('\u00D7', 'صلى الله عليه وسلم')
      .replaceAll('^', 'رضي الله عنهما')
      .replaceAll('\u2019', 'رضي الله عنها')
      .replaceAll('\u2018', 'رحمه الله')
      .replaceAll(RegExp('[\u202A-\u202E\u2066-\u2069]'), '');
}

final _symbolFont = RegExp('[\u00D7^\u2018\u2019\u202A-\u202E\u2066-\u2069]');
final _quranGlyphs = RegExp('[\uFB51-\uFB53]');
final _quranGlyphRun = RegExp(r'[\uFB51-\uFB53](\s*[\uFB51-\uFB53])*\s*');

/// البسملة حرف بحرف من مصحف Tanzil (الرسم العثماني)، أول سطر في assets/data/quran-uthmani.txt
const basmala = '\u0628\u0650\u0633\u0652\u0645\u0650 \u0671\u0644\u0644\u0651\u064E\u0647\u0650 '
    '\u0671\u0644\u0631\u0651\u064E\u062D\u0652\u0645\u064E\u0670\u0646\u0650 '
    '\u0671\u0644\u0631\u0651\u064E\u062D\u0650\u064A\u0645\u0650';

/// «الٓمٓ» حرف بحرف من Tanzil (سورة السجدة، الآية 1)
const alifLamMim = '\u0627\u0644\u0653\u0645\u0653';

/// إخفاء التشكيل للقراءة (من غير ما نغيّر أي حرف)
String stripTashkeel(String s) => s.replaceAll(RegExp('[\u064B-\u065F\u0670\u06D6-\u06ED]'), '');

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
