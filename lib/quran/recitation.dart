import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/audio.dart';
import 'recitation_downloads.dart';
import 'reciters.dart';
import 'surahs.dart';

enum RecitationStatus { idle, loading, playing, paused, error }

/// آخر مكان المستخدم وقف عنده، عشان «كمّل من آخر مكان»
class LastListen {
  final String reciterId;
  final int surah;
  final int index;
  const LastListen(this.reciterId, this.surah, this.index);

  String encode() => '$reciterId|$surah|$index';

  static LastListen? decode(String? raw) {
    final parts = raw?.split('|');
    if (parts == null || parts.length != 3) return null;
    final s = int.tryParse(parts[1]);
    final i = int.tryParse(parts[2]);
    if (s == null || i == null || s < 1 || s > SurahIndex.count || i < 0) return null;
    return LastListen(parts[0], s, i);
  }
}

/// اسم العنصر في قائمة التشغيل («الآية 5» أو «البسملة»): بيظهر في الشاشة وفي الإشعار
String ayahLabel(AyahRef a) => a.bismillah ? S.t('quran_bismillah') : '${S.t('quran_ayah')} ${a.ayah}';

/// تشغيل القرآن بالصوت فوق KashefAudio (المشغّل الواحد للتطبيق).
/// السورة = قائمة تشغيل آيات ورا بعض من غير فواصل، والآية المحمّلة بتشتغل من الموبايل.
/// لما السورة تخلص بيكمّل على اللي بعدها، إلا لو «تكرار السورة» شغال.
class Recitation extends ChangeNotifier {
  Recitation._();
  static final Recitation instance = Recitation._();

  /// صاحب المشغّل (KashefAudio.owner): لو الإذاعة اشتغلت، القرآن بيعرف إنه اتوقف
  static const owner = 'quran_audio';
  static const sleepChoices = [15, 30, 60];

  static const _kReciter = 'quran_reciter';
  static const _kRepeat = 'quran_repeat';
  static const _kLast = 'quran_last';

  SharedPreferences? _prefs;
  RecitationDownloads downloads = RecitationDownloads.instance;

  /// الشاشة بتوصّل الإعدادات أول ما تفتح
  void attach(SharedPreferences prefs) => _prefs ??= prefs;

  Reciter get reciter => reciterById(_prefs?.getString(_kReciter));
  bool get repeat => _prefs?.getBool(_kRepeat) ?? false;
  LastListen? get last => LastListen.decode(_prefs?.getString(_kLast));

  Surah? surah;
  List<AyahRef> _playlist = const [];
  int index = 0;
  RecitationStatus status = RecitationStatus.idle;
  DateTime? sleepAt;
  Timer? _sleepTimer;
  int _token = 0;

  bool get active => status != RecitationStatus.idle && surah != null;
  bool get isPlaying => status == RecitationStatus.playing || status == RecitationStatus.loading;
  int get length => _playlist.length;
  AyahRef? get current => index >= 0 && index < _playlist.length ? _playlist[index] : null;

  void _set(RecitationStatus s) {
    if (status == s) return;
    status = s;
    notifyListeners();
  }

  final List<StreamSubscription<Object?>> _subs = [];

  void _listen(KashefAudio audio) {
    if (_subs.isNotEmpty) return;
    _subs.add(audio.state.listen((ps) {
      if (audio.owner != owner) {
        // حد تاني (الإذاعة) أخد المشغّل
        if (status != RecitationStatus.idle) _set(RecitationStatus.idle);
        return;
      }
      if (status == RecitationStatus.error) return;
      switch (ps.processingState) {
        case ProcessingState.loading:
        case ProcessingState.buffering:
          if (ps.playing) _set(RecitationStatus.loading);
        case ProcessingState.ready:
          _set(ps.playing ? RecitationStatus.playing : RecitationStatus.paused);
        case ProcessingState.completed:
          _onCompleted();
        case ProcessingState.idle:
          break;
      }
    }));
    _subs.add(audio.currentIndexStream.listen((i) {
      if (audio.owner != owner || i == null || i == index || i >= _playlist.length) return;
      index = i;
      _saveLast();
      notifyListeners();
    }));
    _subs.add(audio.errors.listen((_) {
      if (audio.owner == owner) _set(RecitationStatus.error);
    }));
  }

  Future<void> playSurah(Surah s, {int index = 0}) async {
    final audio = KashefAudio.instance;
    surah = s;
    _playlist = surahPlaylist(s.number, s.ayahs, bismillahBefore: s.bismillahBefore);
    this.index = index.clamp(0, _playlist.length - 1);
    if (audio == null) {
      _set(RecitationStatus.error);
      return;
    }
    _listen(audio);
    final token = ++_token;
    status = RecitationStatus.loading;
    notifyListeners();
    await downloads.ensureReady();
    final r = reciter;
    final items = [
      for (final a in _playlist)
        MediaItem(
          id: '${r.id}_$a',
          title: s.name,
          album: S.isAr ? r.nameAr : r.nameEn,
          artist: S.t('app_name'),
          displaySubtitle: ayahLabel(a),
        ),
    ];
    try {
      await audio.playQueue(
        owner: owner,
        items: items,
        sources: [for (final a in _playlist) downloads.sourceFor(r, a)],
        initialIndex: this.index,
        loop: repeat,
      );
      if (token != _token) return;
      audio.onSkipNext = next;
      audio.onSkipPrevious = previous;
      Analytics.action('quran_audio', 'play');
      _saveLast();
    } catch (_) {
      // أغلب الأسباب: السورة مش متحمّلة ومفيش نت
      if (token == _token) _set(RecitationStatus.error);
    }
  }

  Future<void> resume() async {
    final l = last;
    if (l == null) return;
    await SurahIndex.load();
    final s = SurahIndex.byNumber(l.surah);
    if (s == null) return;
    if (l.reciterId != reciter.id) await _prefs?.setString(_kReciter, reciterById(l.reciterId).id);
    await playSurah(s, index: l.index);
  }

  Future<void> next() async {
    final s = surah;
    if (s == null || s.number >= SurahIndex.count) return;
    final n = SurahIndex.byNumber(s.number + 1);
    if (n != null) await playSurah(n);
  }

  Future<void> previous() async {
    final s = surah;
    if (s == null) return;
    // زي أي مشغّل: لو السورة بدأت من بدري، «السابق» بيرجع لأولها
    if (index > 2 || s.number == 1) return playSurah(s);
    final p = SurahIndex.byNumber(s.number - 1);
    if (p != null) await playSurah(p);
  }

  Future<void> togglePause() async {
    final audio = KashefAudio.instance;
    final s = surah;
    if (audio == null || s == null) return;
    if (status == RecitationStatus.error || audio.owner != owner) return playSurah(s, index: index);
    if (audio.playing) {
      await audio.pause();
    } else {
      await audio.play();
    }
  }

  Future<void> stop() async {
    _token++;
    _cancelSleep();
    final audio = KashefAudio.instance;
    if (audio != null && audio.owner == owner) await audio.stop();
    surah = null;
    _playlist = const [];
    status = RecitationStatus.idle;
    notifyListeners();
  }

  Future<void> setReciter(Reciter r) async {
    if (r.id == reciter.id) return;
    await _prefs?.setString(_kReciter, r.id);
    Analytics.action('quran_audio', 'reciter_${r.id}');
    notifyListeners();
    // لو فيه سورة شغالة تكمّل بالقارئ الجديد من نفس الآية
    final s = surah;
    if (s != null && active) await playSurah(s, index: index);
  }

  Future<void> toggleRepeat() async {
    final v = !repeat;
    await _prefs?.setBool(_kRepeat, v);
    final audio = KashefAudio.instance;
    if (audio != null && audio.owner == owner) await audio.setLoop(v);
    notifyListeners();
  }

  /// مؤقّت النوم: التلاوة بتقف بعد عدد الدقايق ده. null = من غير مؤقّت.
  void setSleep(int? minutes) {
    _cancelSleep();
    if (minutes != null) {
      final d = Duration(minutes: minutes);
      sleepAt = DateTime.now().add(d);
      _sleepTimer = Timer(d, () {
        sleepAt = null;
        final audio = KashefAudio.instance;
        if (audio != null && audio.owner == owner) audio.pause();
        notifyListeners();
      });
      Analytics.action('quran_audio', 'sleep_timer');
    }
    notifyListeners();
  }

  void _cancelSleep() {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    sleepAt = null;
  }

  void _onCompleted() {
    final s = surah;
    // loading = السورة الجاية بدأت خلاص: حدث «خلصت» اتكرر، ومش عايزين نتخطى سورة
    if (s == null || status == RecitationStatus.idle || status == RecitationStatus.loading) return;
    Analytics.action('quran_audio', 'complete');
    if (repeat) return; // التكرار بـ LoopMode.all، فمش المفروض نوصل هنا
    if (s.number < SurahIndex.count) {
      next();
    } else {
      // خلص المصحف: آخر مكان يرجع لأوله
      _prefs?.remove(_kLast);
      stop();
    }
  }

  void _saveLast() {
    final s = surah;
    if (s == null) return;
    _prefs?.setString(_kLast, LastListen(reciter.id, s.number, index).encode());
  }

  /// للاختبارات بس: كأن السورة دي شغالة عند العنصر ده من قائمة التشغيل
  @visibleForTesting
  void debugPlaying(Surah s, int index) {
    surah = s;
    _playlist = surahPlaylist(s.number, s.ayahs, bismillahBefore: s.bismillahBefore);
    this.index = index;
    status = RecitationStatus.playing;
    notifyListeners();
  }

  /// للاختبارات بس: يرجّع الحالة لأولها
  @visibleForTesting
  void resetForTest() {
    _token++;
    _cancelSleep();
    _prefs = null;
    surah = null;
    _playlist = const [];
    index = 0;
    status = RecitationStatus.idle;
  }
}
