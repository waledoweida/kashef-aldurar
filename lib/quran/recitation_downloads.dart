import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../services/analytics.dart';
import '../services/file_store.dart';
import 'reciters.dart';
import 'surahs.dart';

/// حالة تحميل سورة لقارئ: كام آية اتحمّلت من كام
class SurahDownload {
  final int done;
  final int total;
  const SurahDownload(this.done, this.total);
  bool get complete => total > 0 && done >= total;
  double get progress => total == 0 ? 0 : done / total;
}

typedef AyahFetcher = Future<void> Function(Uri url, File target);

/// تحميل التلاوات للاستماع من غير نت: آية آية (نفس ملفات EveryAyah.com) في
/// `<ملفات التطبيق>/files/recitations/<فولدر القارئ>/<SSSAAA>.mp3`.
/// الآية المحمّلة بتشتغل من الموبايل، واللي لسه بتشتغل من النت، فالسورة ممكن تتسمع وهي بتتحمّل.
class RecitationDownloads extends ChangeNotifier {
  RecitationDownloads({
    Future<Directory> Function()? rootDir,
    AyahFetcher? fetch,
    this.retryDelay = const Duration(milliseconds: 800),
  })  : _rootDir = rootDir ?? _defaultRoot,
        _fetch = fetch ?? _defaultFetch;

  /// الانتظار قبل إعادة محاولة آية فشلت (بيزيد مع كل محاولة)
  final Duration retryDelay;

  static final RecitationDownloads instance = RecitationDownloads();

  final Future<Directory> Function() _rootDir;
  final AyahFetcher _fetch;

  static Future<Directory> _defaultRoot() async => Directory('${(await FileStore.root()).path}/recitations');

  static Future<void> _defaultFetch(Uri url, File target) async {
    // أقل من 1 كيلو = صفحة خطأ مش صوت
    await FileStore.download(url, target, minBytes: 1024);
  }

  /// كام آية بتتحمّل في نفس الوقت: أسرع من واحدة واحدة ومن غير ضغط على الموقع
  static const parallel = 4;

  Directory? _root;
  Future<void>? _ready;

  /// null = الموبايل مفيهوش مكان للملفات (زي الاختبارات): كل حاجة بتشتغل من النت
  Directory? get rootDir => _root;

  Future<void> ensureReady() => _ready ??= _init();

  Future<void> _init() async {
    try {
      final dir = await _rootDir();
      await dir.create(recursive: true);
      _root = dir;
    } catch (_) {
      _root = null;
    }
  }

  /// أسماء الملفات المحمّلة لكل قارئ: بتتقري من الموبايل مرة واحدة وبتتحدّث مع التحميل والمسح،
  /// عشان قائمة الـ 114 سورة ماتلفّش على الملفات مع كل بناء للشاشة.
  final Map<String, Set<String>> _files = {};

  Set<String> _filesOf(Reciter r) => _files.putIfAbsent(r.folder, () {
        final d = _dirOf(r);
        if (d == null || !d.existsSync()) return <String>{};
        return {
          for (final f in d.listSync())
            if (f is File && f.path.endsWith('.mp3')) f.uri.pathSegments.last,
        };
      });

  Directory? _dirOf(Reciter r) => _root == null ? null : Directory('${_root!.path}/${r.folder}');

  bool has(Reciter r, int surah, int ayah) => _root != null && _filesOf(r).contains(ayahFileName(surah, ayah));

  /// مسار الملف لو متحمّل، وإلا null
  String? localPath(Reciter r, int surah, int ayah) =>
      has(r, surah, ayah) ? '${_dirOf(r)!.path}/${ayahFileName(surah, ayah)}' : null;

  /// المصدر اللي يتشغّل: الملف لو متحمّل، والرابط لو لسه
  String sourceFor(Reciter r, AyahRef a) =>
      localPath(r, a.fileSurah, a.fileAyah) ?? ayahUrl(r, a.fileSurah, a.fileAyah);

  /// السور اللي بتتحمّل دلوقتي: "<فولدر>|<سورة>" ← التقدّم
  final Map<String, SurahDownload> _active = {};
  final List<(Reciter, Surah)> _queue = [];
  final Set<String> _cancelled = {};
  bool _running = false;

  /// آخر تحميل وقف عشان مفيش نت: الشاشة بتعرض OfflineMessage لحد ما المستخدم يجرّب تاني
  bool offline = false;

  static String _key(Reciter r, int surah) => '${r.folder}|$surah';

  bool isQueued(Reciter r, int surah) =>
      _active.containsKey(_key(r, surah)) || _queue.any((q) => q.$1.folder == r.folder && q.$2.number == surah);

  bool get busy => _running || _queue.isNotEmpty;

  SurahDownload status(Reciter r, Surah s) {
    final now = _active[_key(r, s.number)];
    if (now != null) return now;
    if (_root == null) return SurahDownload(0, s.ayahs);
    final files = _filesOf(r);
    var done = 0;
    for (var a = 1; a <= s.ayahs; a++) {
      if (files.contains(ayahFileName(s.number, a))) done++;
    }
    return SurahDownload(done, s.ayahs);
  }

  /// يضيف سورة لطابور التحميل. البسملة (ملف الفاتحة 1:1) بتتحمّل معاها لو السورة ليها بسملة.
  Future<void> enqueue(Reciter r, Surah s) async {
    await ensureReady();
    if (_root == null || isQueued(r, s.number) || status(r, s).complete) return;
    offline = false;
    _cancelled.remove(_key(r, s.number));
    _queue.add((r, s));
    Analytics.action('quran_audio', 'download');
    notifyListeners();
    if (!_running) unawaited(_run());
  }

  void cancel(Reciter r, int surah) {
    final k = _key(r, surah);
    _queue.removeWhere((q) => q.$1.folder == r.folder && q.$2.number == surah);
    if (_active.containsKey(k)) _cancelled.add(k);
    notifyListeners();
  }

  Future<void> _run() async {
    _running = true;
    try {
      while (_queue.isNotEmpty) {
        final (r, s) = _queue.removeAt(0);
        final k = _key(r, s.number);
        final files = _filesOf(r);
        final need = <AyahRef>[
          if (s.bismillahBefore) AyahRef(s.number, 0, bismillah: true),
          for (var a = 1; a <= s.ayahs; a++) AyahRef(s.number, a),
        ].where((a) => !files.contains(ayahFileName(a.fileSurah, a.fileAyah))).toList();
        var done = status(r, s).done;
        _active[k] = SurahDownload(done, s.ayahs);
        notifyListeners();
        var failed = false;
        for (var i = 0; i < need.length && !failed && !_cancelled.contains(k); i += parallel) {
          final batch = need.skip(i).take(parallel);
          final results = await Future.wait(batch.map((a) => _get(r, a)));
          if (results.contains(false)) failed = true;
          done = status(r, s).done;
          if (_active.containsKey(k)) _active[k] = SurahDownload(done, s.ayahs);
          notifyListeners();
        }
        _active.remove(k);
        _cancelled.remove(k);
        if (failed) {
          // من غير نت مالوش لازمة نكمّل الطابور: كله هيفشل. المستخدم يجرّب تاني لما النت يرجع.
          offline = true;
          _queue.clear();
        }
        notifyListeners();
      }
    } finally {
      _running = false;
      notifyListeners();
    }
  }

  /// آية واحدة، بتتجرّب تلات مرات قبل ما نقول مفيش نت
  Future<bool> _get(Reciter r, AyahRef a) async {
    final name = ayahFileName(a.fileSurah, a.fileAyah);
    if (_filesOf(r).contains(name)) return true;
    final target = File('${_dirOf(r)!.path}/$name');
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _fetch(Uri.parse(ayahUrl(r, a.fileSurah, a.fileAyah)), target);
        _filesOf(r).add(name);
        return true;
      } catch (_) {
        if (attempt < 2) await Future<void>.delayed(retryDelay * (attempt + 1));
      }
    }
    return false;
  }

  /// المساحة اللي التلاوات واخداها بالبايت (لقارئ واحد أو للكل)
  Future<int> usedBytes([Reciter? r]) async {
    await ensureReady();
    final dir = r == null ? _root : _dirOf(r);
    if (dir == null || !await dir.exists()) return 0;
    var bytes = 0;
    await for (final f in dir.list(recursive: true)) {
      if (f is File) bytes += await f.length();
    }
    return bytes;
  }

  /// السور اللي متحمّلة كاملة لقارئ (لصفحة التحميلات)
  List<Surah> completeSurahs(Reciter r, List<Surah> all) => [
        for (final s in all)
          if (status(r, s).complete) s,
      ];

  Future<void> deleteSurah(Reciter r, Surah s) async {
    await ensureReady();
    cancel(r, s.number);
    final d = _dirOf(r);
    if (d == null) return;
    for (var a = 1; a <= s.ayahs; a++) {
      final f = File('${d.path}/${ayahFileName(s.number, a)}');
      if (await f.exists()) await f.delete();
      _filesOf(r).remove(ayahFileName(s.number, a));
    }
    notifyListeners();
  }

  Future<void> deleteReciter(Reciter r) async {
    await ensureReady();
    _queue.removeWhere((q) => q.$1.folder == r.folder);
    _cancelled.addAll(_active.keys.where((k) => k.startsWith('${r.folder}|')));
    final d = _dirOf(r);
    if (d != null && await d.exists()) await d.delete(recursive: true);
    _files.remove(r.folder);
    notifyListeners();
  }
}
