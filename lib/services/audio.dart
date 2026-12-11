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
    _player.playbackEventStream.listen(_broadcast, onError: (Object _, StackTrace __) => _broadcast(null));
    _player.playerStateStream.listen((_) => _broadcast(null));
  }

  Stream<PlayerState> get state => _player.playerStateStream;
  bool get playing => _player.playing;

  /// رابط (إذاعة أو تحميل) أو ملف محفوظ على الموبايل
  Future<void> playSource({required String id, required String title, required String album, required String source}) async {
    mediaItem.add(MediaItem(id: id, title: title, album: album));
    if (source.startsWith('/')) {
      await _player.setFilePath(source);
    } else {
      await _player.setUrl(source);
    }
    await _player.play();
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
      controls: [playing ? MediaControl.pause : MediaControl.play, MediaControl.stop],
      androidCompactActionIndices: const [0, 1],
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
