import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

/// مشغّل الصوت الوحيد في التطبيق (الإذاعة والقرآن).
/// audio_service بيخلّيه شغال والشاشة مقفولة، وبيحط أزرار التشغيل في الإشعار وعلى السماعة.
/// مشغّل واحد بس عشان مايبقاش فيه صوتين شغالين فوق بعض.
class KashefAudio extends BaseAudioHandler {
  final _player = AudioPlayer();

  static KashefAudio? _instance;

  /// null لو التهيئة فشلت (زي الاختبارات): الشاشات بتعرض رسالة بدل ما تقع
  static KashefAudio? get instance => _instance;

  static Future<void> init() async {
    if (_instance != null) return;
    try {
      _instance = await AudioService.init(
        builder: KashefAudio.new,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.kashefaldurar.audio',
          androidNotificationChannelName: 'Kashef Al-Durar audio',
          androidNotificationOngoing: true,
        ),
      );
    } catch (_) {
      _instance = null;
    }
  }

  KashefAudio() {
    _player.playbackEventStream.listen(_broadcast, onError: (Object e, StackTrace __) {
      _errors.add(e);
      _broadcast(null);
    });
    _player.playerStateStream.listen((_) => _broadcast(null));
    // في قائمة التشغيل (القرآن) الإشعار بيعرض الآية اللي شغالة دلوقتي
    _player.currentIndexStream.listen((i) {
      final items = _queueItems;
      if (i != null && i >= 0 && i < items.length) mediaItem.add(items[i]);
    });
  }

  final _errors = StreamController<Object>.broadcast();
  List<MediaItem> _queueItems = const [];

  /// مين شغّال على المشغّل دلوقتي ('radio' أو 'quran_audio'): الشاشة اللي مش صاحبة الصوت
  /// بتعرف إن حد تاني أخد المشغّل فتقف عن متابعته.
  String? owner;

  /// أزرار التالي والسابق في الإشعار والسماعة بتروح لصاحب قائمة التشغيل (التالي = السورة الجاية)
  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;

  Stream<PlayerState> get state => _player.playerStateStream;
  Stream<int?> get currentIndexStream => _player.currentIndexStream;
  Stream<Object> get errors => _errors.stream;
  bool get playing => _player.playing;
  int? get currentIndex => _player.currentIndex;

  void _takeOver(String? newOwner) {
    owner = newOwner;
    onSkipNext = null;
    onSkipPrevious = null;
    _queueItems = const [];
  }

  /// رابط (إذاعة أو تحميل) أو ملف محفوظ على الموبايل
  Future<void> playSource({required String id, required String title, required String album, required String source}) async {
    _takeOver('radio');
    await _player.setLoopMode(LoopMode.off);
    mediaItem.add(MediaItem(id: id, title: title, album: album));
    if (source.startsWith('/')) {
      await _player.setFilePath(source);
    } else {
      // البث لو ماردّش في 20 ثانية نعتبره واقف، بدل ما الشاشة تفضل بتحمّل على طول
      await _player.setUrl(source).timeout(const Duration(seconds: 20));
    }
    // play() بترجع لما الصوت يقف، مش لما يبدأ، فمانستناهاش
    unawaited(_player.play());
  }

  /// قائمة تشغيل متتابعة من غير فواصل (السورة = آية ورا آية). كل مصدر رابط أو مسار ملف على الموبايل.
  Future<void> playQueue({
    required String owner,
    required List<MediaItem> items,
    required List<String> sources,
    int initialIndex = 0,
    bool loop = false,
  }) async {
    assert(items.length == sources.length);
    _takeOver(owner);
    _queueItems = items;
    queue.add(items);
    if (initialIndex >= 0 && initialIndex < items.length) mediaItem.add(items[initialIndex]);
    await _player.setLoopMode(loop ? LoopMode.all : LoopMode.off);
    await _player.setAudioSources(
      [for (final s in sources) s.startsWith('/') ? AudioSource.file(s) : AudioSource.uri(Uri.parse(s))],
      initialIndex: initialIndex,
      initialPosition: Duration.zero,
    );
    unawaited(_player.play());
  }

  Future<void> setLoop(bool loop) => _player.setLoopMode(loop ? LoopMode.all : LoopMode.off);

  Future<void> seekToIndex(int index) => _player.seek(Duration.zero, index: index);

  @override
  Future<void> skipToNext() async {
    final f = onSkipNext;
    if (f != null) return f();
    await _player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    final f = onSkipPrevious;
    if (f != null) return f();
    await _player.seekToPrevious();
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    await super.stop();
  }

  void _broadcast(PlaybackEvent? _) {
    final playing = _player.playing;
    playbackState.add(playbackState.value.copyWith(
      controls: _queueItems.isEmpty
          ? [playing ? MediaControl.pause : MediaControl.play, MediaControl.stop]
          : [MediaControl.skipToPrevious, playing ? MediaControl.pause : MediaControl.play, MediaControl.skipToNext],
      androidCompactActionIndices: _queueItems.isEmpty ? const [0, 1] : const [0, 1, 2],
      processingState: switch (_player.processingState) {
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: playing,
    ));
  }
}
