import 'package:flutter_test/flutter_test.dart';
import 'package:kashef_aldurar/library/library.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// بيانات تجربة مش كتب حقيقية
const sampleLibrary = '''
{"books": [
  {"id": "a", "title": "كتاب تجربة أول", "author": "كاتب تجربة", "category": "قسم أ", "file": "books/a.pdf", "size": 2621440},
  {"id": "b", "title": "كتاب تجربة تاني", "category": "قسم ب", "file": "books/b.txt", "description": "وصف للتجربه"},
  {"id": "c", "title": "كتاب تجربة تالت", "category": "قسم أ", "file": "https://example.com/c.pdf"},
  {"id": "a", "title": "مكرر", "file": "x.pdf"},
  {"id": "bad1", "title": "مسار برا", "file": "../secret.pdf"},
  {"id": "bad2", "title": "http", "file": "http://example.com/x.pdf"},
  {"id": "bad3", "title": "صيغة", "file": "x.epub", "format": "epub"},
  {"id": "", "title": "من غير رقم", "file": "x.pdf"}
]}
''';

void main() {
  test('القائمة بتتقري وبتشيل الغلط والمكرر', () {
    final c = LibraryCatalog.parse(sampleLibrary);
    expect(c.books.map((b) => b.id), ['a', 'b', 'c']);
    expect(c.books[1].isText, isTrue);
    expect(c.books[0].isText, isFalse);
    expect(c.categories, ['قسم أ', 'قسم ب']);
    expect(LibraryCatalog.parse('not json').books, isEmpty);
    expect(LibraryCatalog.parse('{"books": 3}').books, isEmpty);
  });

  test('الفلترة بالقسم والبحث والمفضلة', () {
    final c = LibraryCatalog.parse(sampleLibrary);
    expect(c.filter(category: 'قسم أ').map((b) => b.id), ['a', 'c']);
    expect(c.filter(query: 'الوصف').map((b) => b.id), isEmpty);
    expect(c.filter(query: 'وصف للتجربة').map((b) => b.id), ['b']);
    expect(c.filter(query: 'كاتب').map((b) => b.id), ['a']);
    expect(c.filter(only: {'c'}).map((b) => b.id), ['c']);
  });

  test('الحجم بيتكتب مقروء', () {
    expect(formatSize(0), '');
    expect(formatSize(2048), '2 KB');
    expect(formatSize(2621440), '2.5 MB');
  });

  test('المفضلة واللي اتقرا ومكان القراءة بيتحفظوا', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final s = LibraryStore(prefs);
    await s.toggleFavorite('a');
    await s.toggleRead('b');
    expect(LibraryStore(prefs).isFavorite('a'), isTrue);
    expect(LibraryStore(prefs).isRead('b'), isTrue);
    await s.toggleFavorite('a');
    expect(s.isFavorite('a'), isFalse);
    await s.setPosition('b', 1.7);
    expect(s.position('b'), 1.0);
  });

  test('القائمة من النت بتتحفظ، ولو النت فاصل بنستخدم المحفوظ', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    LibraryRepo.fetcher = () async => sampleLibrary;
    expect((await LibraryRepo.load(prefs)).books.length, 3);
    LibraryRepo.fetcher = () async => null;
    expect((await LibraryRepo.load(prefs)).books.length, 3);
    LibraryRepo.fetcher = () async => '<html>error</html>';
    expect((await LibraryRepo.load(prefs)).books.length, 3);
    LibraryRepo.fetcher = null;
  });
}
