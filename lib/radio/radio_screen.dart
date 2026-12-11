import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../services/analytics.dart';
import '../services/audio.dart';
import '../services/remote_settings.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// إذاعة القرآن الكريم: شاشة تشغيل كاملة للقناة (شعار، «بث مباشر»، زرار كبير).
/// البث محتاج نت بطبيعته، ولو النت مش موجود بتظهر رسالة واضحة.
/// الصوت شغال من خلال audio_service، فبيكمّل لما تقفل الشاشة أو تخرج من التطبيق،
/// والتحكم فيه من الإشعار. ولما ترجع للشاشة بتلاقيها عارفة إن الإذاعة شغالة.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

class _RadioScreenState extends State<RadioScreen> with SingleTickerProviderStateMixin {
  /// المحطة اللي شغالة أو اللي اتشغلت آخر مرة
  String? _currentId;

  /// المحطة اللي ظاهرة في الشاشة (لو فيه أكتر من محطة)
  String? _selectedId;
  bool _failed = false;
  StreamSubscription<Object>? _errors;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void initState() {
    super.initState();
    final audio = KashefAudio.instance;
    // رجعت للشاشة والإذاعة شغالة في الخلفية: نعرضها شغالة
    if (audio != null && audio.owner == 'radio') _playingUrl = audio.mediaItem.value?.id;
    // البث ممكن يقف في النص (النت فصل أو الرابط اتغيّر): نعرض الرسالة بدل ما الزرار يفضل شغال
    _errors = audio?.errors.listen((_) {
      if (mounted && _currentId != null && audio.owner == 'radio') setState(() => _failed = true);
    });
  }

  String? _playingUrl;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_selectedId != null) return;
    final scope = AppScope.of(context);
    final stations = scope.remote.stations;
    final restored = stations.where((s) => s.url == _playingUrl).firstOrNull;
    if (restored != null) _currentId = restored.id;
    final saved = scope.prefs.getString('radio_station');
    _selectedId = restored?.id ?? stations.where((s) => s.id == saved).firstOrNull?.id ?? stations.first.id;
  }

  @override
  void dispose() {
    _errors?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _play(RadioStation st) async {
    HapticFeedback.selectionClick();
    final audio = KashefAudio.instance;
    AppScope.of(context).prefs.setString('radio_station', st.id);
    setState(() {
      _currentId = st.id;
      _selectedId = st.id;
      _failed = false;
    });
    if (audio == null) {
      setState(() => _failed = true);
      return;
    }
    try {
      await audio.playSource(
        id: st.url,
        title: S.isAr ? st.nameAr : st.nameEn,
        album: S.t('f_radio'),
        source: st.url,
      );
      Analytics.action('radio', 'play_${st.id}');
    } catch (_) {
      // أغلب الأسباب: مفيش نت، أو رابط البث وقف (بيتغيّر من لوحة التحكم)
      if (mounted) setState(() => _failed = true);
      Analytics.action('radio', 'fail_${st.id}');
    }
  }

  Future<void> _stop() async {
    HapticFeedback.selectionClick();
    await KashefAudio.instance?.stop();
    Analytics.action('radio', 'stop');
    if (mounted) setState(() => _currentId = null);
  }

  void _select(RadioStation st) {
    if (st.id == _selectedId) return;
    setState(() => _selectedId = st.id);
    // لو الإذاعة شغالة، اختيار محطة تانية بيشغّلها على طول
    if (_currentId != null) _play(st);
  }

  @override
  Widget build(BuildContext context) {
    final stations = AppScope.of(context).remote.stations;
    final st = stations.where((s) => s.id == _selectedId).firstOrNull ?? stations.first;
    final audio = KashefAudio.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(S.t('f_radio')),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: Container(
        key: const ValueKey('radio_player'),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: dark ? const [AppColors.greenDark, Colors.black] : const [AppColors.green, AppColors.greenDark],
          ),
        ),
        child: SafeArea(
          child: StreamBuilder<PlayerState>(
            stream: audio?.state,
            builder: (context, snap) {
              final active = _currentId == st.id;
              final ps = snap.data;
              final loading = active &&
                  !_failed &&
                  (ps?.processingState == ProcessingState.loading || ps?.processingState == ProcessingState.buffering);
              final playing = active && !_failed && (ps?.playing ?? false) && !loading;
              if (playing && !_pulse.isAnimating) _pulse.repeat();
              if (!playing && _pulse.isAnimating) _pulse.stop();
              return LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                        if (stations.length > 1) _stationPicker(stations),
                        const SizedBox(height: 12),
                        _artwork(playing, math.min(box.maxWidth * 0.62, 260)),
                        const SizedBox(height: 24),
                        _liveBadge(playing),
                        const SizedBox(height: 14),
                        Text(
                          S.isAr ? st.nameAr : st.nameEn,
                          key: const ValueKey('radio_station_name'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          S.t(loading
                              ? 'radio_loading'
                              : playing
                                  ? 'radio_background_hint'
                                  : 'radio_tap_to_listen'),
                          key: const ValueKey('radio_status'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.goldLight, fontSize: 14),
                        ),
                        const SizedBox(height: 28),
                        _bigButton(st, playing: playing, loading: loading),
                        if (_failed)
                          Card(
                            margin: const EdgeInsets.only(top: 24),
                            child: OfflineMessage(messageKey: 'offline_radio', onRetry: () => _play(st)),
                          ),
                      ]),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _stationPicker(List<RadioStation> stations) => Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final s in stations)
            ChoiceChip(
              key: ValueKey('radio_station_${s.id}'),
              label: Text(S.isAr ? s.nameAr : s.nameEn),
              selected: s.id == _selectedId,
              selectedColor: AppColors.gold,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              labelStyle: TextStyle(
                  color: s.id == _selectedId ? AppColors.greenDark : Colors.white, fontWeight: FontWeight.w700),
              side: const BorderSide(color: AppColors.gold),
              showCheckmark: false,
              onSelected: (_) => _select(s),
            ),
        ],
      );

  /// شعار الإذاعة: دواير دهبي بتنبض والبث شغال
  Widget _artwork(bool playing, double size) => SizedBox(
        key: const ValueKey('radio_artwork'),
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => CustomPaint(
            painter: _PulsePainter(playing ? _pulse.value : null),
            child: Center(
              child: Container(
                width: size * 0.62,
                height: size * 0.62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(colors: [AppColors.green, AppColors.greenDark]),
                  border: Border.all(color: AppColors.gold, width: 3),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: 24)],
                ),
                padding: EdgeInsets.all(size * 0.08),
                child: FittedBox(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.radio_rounded, color: AppColors.goldLight, size: size * 0.16),
                    const SizedBox(height: 4),
                    Text(
                      S.t('radio_brand'),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                          fontFamily: quranFont, color: AppColors.goldLight, fontSize: size * 0.075, height: 1.6),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _liveBadge(bool playing) => Container(
        key: const ValueKey('radio_live'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: playing ? Colors.red.shade700 : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: playing ? Colors.white : Colors.white54, shape: BoxShape.circle)),
          const SizedBox(width: 6),
          Text(S.t('f_radio_sub'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      );

  Widget _bigButton(RadioStation st, {required bool playing, required bool loading}) => SizedBox(
        width: 84,
        height: 84,
        child: loading
            ? const Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(color: AppColors.gold, strokeWidth: 3),
              )
            : IconButton.filled(
                key: const ValueKey('radio_toggle'),
                tooltip: playing ? S.t('radio_stop') : S.t('radio_play'),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.gold,
                  shadowColor: Colors.black,
                  elevation: 6,
                ),
                iconSize: 46,
                icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded, color: AppColors.greenDark),
                onPressed: () => playing ? _stop() : _play(st),
              ),
      );
}

/// تلات دواير بتكبر وتختفي من حوالين الشعار، ولو مش شغالة دايرة ثابتة خفيفة
class _PulsePainter extends CustomPainter {
  final double? t;
  const _PulsePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final inner = size.width * 0.31;
    final outer = size.width * 0.5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final t = this.t;
    if (t == null) {
      paint.color = AppColors.gold.withValues(alpha: 0.25);
      canvas.drawCircle(c, inner + (outer - inner) * 0.45, paint);
      return;
    }
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      paint.color = AppColors.gold.withValues(alpha: (1 - p) * 0.7);
      canvas.drawCircle(c, inner + (outer - inner) * p, paint);
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}
