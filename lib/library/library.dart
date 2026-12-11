import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../content/content.dart' show normalizeArabic;
import '../services/analytics.dart';
import '../services/file_store.dart';

/// كتاب في المكتبة. القائمة كلها في docs/files/library.json على GitHub Pages،
/// فصاحب المشروع يزوّد كتب من غير تحديث للتطبيق.
class LibraryBook {
  final String id;
  final String title;
  final String author;
  final String description;
  final String category;

  /// مسار جوه docs/files أو رابط https كامل
  final String file;

  /// pdf بيتفتح في تطبيق الـ PDF اللي على الموبايل، وtxt بيتقري جوه التطبيق
  final String format;
  final int size;
  final String source;

  const LibraryBook({
    required this.id,
    required this.title,
    required this.file,
    this.author = '',
    this.description = '',
    this.category = '',
    this.format = 'pdf',
    this.size = 0,
    this.source = '',
  });

  bool get isText => format == 'txt';

  static LibraryBook? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = '${j['id'] ?? ''}'.trim();
    final title = '${j['title'] ?? ''}'.trim();
    final file = '${j['file'] ?? ''}'.trim();
    if (id.isEmpty || title.isEmpty || file.isEmpty) return null;
    // المسارات بس جوه docs/files أو https، عشان القائمة ماتوجّهش التطبيق لحاجة تانية
    if (file.contains('..') || (file.contains('://') && !file.startsWith('https://'))) return null;
    final format = '${j['format'] ?? (file.toLowerCase().endsWith('.txt') ? 'txt' : 'pdf')}'.toLowerCase();
    if (format != 'pdf' && format != 'txt') return null;
    return LibraryBook(
      id: id,
      title: title,
      file: file,
      author: '${j['author'] ?? ''}'.trim(),
      description: '${j['description'] ?? ''}'.trim(),
      category: '${j['category'] ?? ''}'.trim(),
      format: format,
      size: j['size'] is num ? (j['size'] as num).toInt() : 0,
      source: '${j['source'] ?? ''}'.trim(),
    );
  }
}

class LibraryCatalog {
  final List<LibraryBook> books;
  const LibraryCatalog(this.books);

  static const empty = LibraryCatalog([]);

  static LibraryCatalog parse(String raw) {
    try {
      final j = jsonDecode(raw);
      final list = j is Map ? j['books'] : null;
      if (list is! List) return empty;
      final seen = <String>{};
      final books = <LibraryBook>[];
      for (final b in list) {
        final book = LibraryBook.fromJson(b);
        if (book != null && seen.add(book.id)) books.add(book);
      }
      return LibraryCatalog(books);
    } catch (_) {
      return empty;
    }
  }

  List<String> get categories {
    final out = <String>[];
    for (final b in books) {
      if (b.category.isNotEmpty && !out.contains(b.category)) out.add(b.category);
    }
    return out;
  }

  List<LibraryBook> filter({String category = '', String query = '', Set<String>? only}) {
    final q = normalizeArabic(query);
    return books.where((b) {
      if (category.isNotEmpty && b.category != category) return false;
      if (only != null && !only.contains(b.id)) return false;
      if (q.isEmpty) return true;
      return normalizeArabic('${b.title} ${b.author} ${b.description}').contains(q);
    }).toList();
  }
}

/// تحميل القائمة: من النت لو متاح، وإلا آخر نسخة اتحفظت
class LibraryRepo {
  static const _cacheKey = 'library_catalog';

  /// للاختبارات: بدل النت
  @visibleForTesting
  static Future<String?> Function()? fetcher;

  static Future<String?> _fetch() async {
    if (fetcher != null) return fetcher!();
    try {
      final res = await http.get(FileStore.urlFor('library.json')).timeout(const Duration(seconds: 10));
      return res.statusCode == 200 ? utf8.decode(res.bodyBytes) : null;
    } catch (_) {
      return null;
    }
  }

  static LibraryCatalog cached(SharedPreferences prefs) => LibraryCatalog.parse(prefs.getString(_cacheKey) ?? '');

  static Future<LibraryCatalog> load(SharedPreferences prefs) async {
    final raw = await _fetch();
    if (raw != null) {
      final c = LibraryCatalog.parse(raw);
      // قائمة بايظة مانمسحش بيها اللي محفوظ
      if (c.books.isNotEmpty || raw.contains('"books"')) {
        await prefs.setString(_cacheKey, raw);
        return c;
      }
    }
    return cached(prefs);
  }
}

/// الملفات المحمّلة. متفصولة عشان الاختبارات تبدّلها من غير path_provider.
class LibraryFiles {
  @visibleForTesting
  static Future<File?> Function(String path)? cachedOverride;

  static Future<File?> cached(LibraryBook b) => (cachedOverride ?? FileStore.cached)(b.file);

  static Future<File> download(LibraryBook b, {void Function(double? p)? onProgress}) =>
      FileStore.ensure(b.file, onProgress: onProgress);

  static Future<void> delete(LibraryBook b) async {
    final f = await cached(b);
    if (f != null && await f.exists()) await f.delete();
  }
}

/// المفضّلة، واللي اتقرا، ومكان القراءة في الكتب النصية
class LibraryStore extends ChangeNotifier {
  final SharedPreferences prefs;
  LibraryStore(this.prefs);

  static const _favKey = 'library_fav', _readKey = 'library_read';

  Set<String> get favorites => (prefs.getStringList(_favKey) ?? const []).toSet();
  Set<String> get read => (prefs.getStringList(_readKey) ?? const []).toSet();

  bool isFavorite(String id) => favorites.contains(id);
  bool isRead(String id) => read.contains(id);

  Future<void> _toggle(String key, String id) async {
    final s = (prefs.getStringList(key) ?? const []).toSet();
    s.contains(id) ? s.remove(id) : s.add(id);
    await prefs.setStringList(key, s.toList()..sort());
    notifyListeners();
  }

  Future<void> toggleFavorite(String id) async {
    await _toggle(_favKey, id);
    Analytics.action('library', 'fav');
  }

  Future<void> toggleRead(String id) async {
    await _toggle(_readKey, id);
    Analytics.action('library', 'read');
  }

  /// مكان القراءة في الكتاب النصي كنسبة من 0 لـ 1
  double position(String id) => prefs.getDouble('library_pos_$id') ?? 0;
  Future<void> setPosition(String id, double p) => prefs.setDouble('library_pos_$id', p.clamp(0.0, 1.0));
}

String formatSize(int bytes) {
  if (bytes <= 0) return '';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}
