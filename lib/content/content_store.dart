import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics.dart';

/// اللي المستخدم بيعمله في المحتوى: المفضّلة، وتقدّم أذكار النهارده، والأحاديث اللي اتحفظت،
/// والأبواب اللي خلصت. كله في shared_preferences بس، من غير حساب ولا نت.
class ContentStore extends ChangeNotifier {
  final SharedPreferences prefs;
  final DateTime Function() now;
  ContentStore(this.prefs, {DateTime Function()? now}) : now = now ?? DateTime.now;

  // المفضّلة
  Set<String> favorites(String book) => (prefs.getStringList('fav_$book') ?? const []).toSet();
  bool isFavorite(String book, String item) => favorites(book).contains(item);

  Future<void> toggleFavorite(String book, String item) async {
    final f = favorites(book);
    if (!f.remove(item)) {
      f.add(item);
      Analytics.action(book, 'fav');
    }
    await prefs.setStringList('fav_$book', f.toList()..sort());
    notifyListeners();
  }

  // تقدّم الأذكار: بيتحفظ لليوم ده بس، وتاني يوم بيبدأ من الأول
  String _dayKey(String book) => 'progress_${book}_${Analytics.day(now())}';

  /// كام مرة اتقال الذكر النهارده
  int done(String book, String item) => _progress(book)[item] ?? 0;

  Map<String, int> _progress(String book) {
    final raw = prefs.getStringList(_dayKey(book)) ?? const [];
    final out = <String, int>{};
    for (final e in raw) {
      final i = e.lastIndexOf('=');
      if (i <= 0) continue;
      out[e.substring(0, i)] = int.tryParse(e.substring(i + 1)) ?? 0;
    }
    return out;
  }

  /// ضغطة على العدّاد. بترجع true لو الذكر خلص بالضغطة دي.
  Future<bool> tap(String book, String item, int target) async {
    final p = _progress(book);
    final current = p[item] ?? 0;
    if (current >= target) return false;
    p[item] = current + 1;
    await _cleanOldDays(book);
    await prefs.setStringList(_dayKey(book), [for (final e in p.entries) '${e.key}=${e.value}']);
    notifyListeners();
    return current + 1 >= target;
  }

  Future<void> resetToday(String book) async {
    await prefs.remove(_dayKey(book));
    notifyListeners();
  }

  /// تصفير عناصر معيّنة بس (باب واحد من حصن المسلم) من غير ما نلمس باقي الكتاب
  Future<void> resetItems(String book, Iterable<String> items) async {
    final p = _progress(book);
    final before = p.length;
    p.removeWhere((k, _) => items.contains(k));
    if (p.length == before) return;
    await prefs.setStringList(_dayKey(book), [for (final e in p.entries) '${e.key}=${e.value}']);
    notifyListeners();
  }

  /// أيام قديمة مالهاش لازمة، فبنمسحها عشان المساحة ماتكبرش مع الوقت
  Future<void> _cleanOldDays(String book) async {
    final today = _dayKey(book);
    for (final k in prefs.getKeys().where((k) => k.startsWith('progress_${book}_') && k != today).toList()) {
      await prefs.remove(k);
    }
  }

  // إعدادات القراءة: حجم خط الذكر، وإخفاء التشكيل
  static const minFont = 18.0;
  static const maxFont = 44.0;
  double get fontSize => (prefs.getDouble('content_font_size') ?? 26).clamp(minFont, maxFont);

  Future<void> setFontSize(double v) async {
    await prefs.setDouble('content_font_size', v.clamp(minFont, maxFont));
    notifyListeners();
  }

  bool get hideTashkeel => prefs.getBool('content_hide_tashkeel') ?? false;

  Future<void> setHideTashkeel(bool v) async {
    await prefs.setBool('content_hide_tashkeel', v);
    notifyListeners();
  }

  // الحفظ (الأربعون النووية) والأبواب اللي خلصت (الدين الإسلامي): نفس الفكرة، مجموعة أرقام
  Set<String> marked(String book, String kind) => (prefs.getStringList('${kind}_$book') ?? const []).toSet();
  bool isMarked(String book, String kind, String id) => marked(book, kind).contains(id);

  Future<void> setMarked(String book, String kind, String id, bool value) async {
    final m = marked(book, kind);
    final changed = value ? m.add(id) : m.remove(id);
    if (!changed) return;
    if (value) Analytics.action(book, kind);
    await prefs.setStringList('${kind}_$book', m.toList()..sort());
    notifyListeners();
  }
}
