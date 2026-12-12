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

/// إذاعة القرآن الكريم: شاشة تشغيل كاملة للقناة.
/// الشعار نفسه زرار (تدوس عليه يشغّل أو يوقف)، وحواليه نجمة دهبي بتلف ودواير بتنبض
/// والبث شغال، وتحته موجات صوت بتتحرك، وعدّاد «بتسمع من»، و«إيقاف تلقائي» بعد مدة.
/// البث محتاج نت بطبيعته، ولو النت مش موجود بتظهر رسالة واضحة.
/// الصوت شغال من خلال audio_service، فبيكمّل لما تقفل الشاشة أو تخرج من التطبيق،
/// والتحكم فيه من الإشعار. ولما ترجع للشاشة بتلاقيها عارفة إن الإذاعة شغالة.
class RadioScreen extends StatefulWidget {
  const RadioScreen({super.key});

  @override
  State<RadioScreen> createState() => _RadioScreenState();
}

/// الإيقاف التلقائي: بيفضل شغال حتى لو خرجت من الشاشة، لأن الإذاعة نفسها بتكمّل في الخلفية.
class RadioSleepTimer {
  RadioSleepTimer._();

  static Timer? _timer;

  /// إمتى الإذاعة هتقف (null = مفيش إيقاف تلقائي)
  static final endsAt = ValueNotifier<DateTime?>(null);

  /// المدة اللي اتختارت (عشان زرارها يفضل منوّر)
  static int? minutes;

  /// المدد اللي بتظهر كاختيارات (بالدقايق)
  static const options = [15, 30, 60];

  static void start(int m, {DateTime Function()? now}) {
    _timer?.cancel();
    final d = Duration(minutes: m);
    minutes = m;
    endsAt.value = (now ?? DateTime.now)().add(d);
    _timer = Timer(d, () {
      _timer = null;
      minutes = null;
      endsAt.value = null;
      final audio = KashefAudio.instance;
      if (audio != null && audio.owner == 'radio') audio.stop();
    });
  }

  static void cancel() {
    _timer?.cancel();
    _timer = null;
    minutes = null;
    endsAt.value = null;
  }
}

class _RadioScreenState extends State<RadioScreen> with TickerProviderStateMixin {
  /// المحطة اللي شغالة أو اللي اتشغلت آخر مرة
  String? _currentId;

  /// المحطة اللي ظاهرة في الشاشة (لو فيه أكتر من محطة)
  String? _selectedId;
  bool _failed = false;
  StreamSubscription<Object>? _errors;
  String? _playingUrl;

  /// بداية الاستماع؛ static عشان لو خرجت ورجعت والإذاعة شغالة العدّاد يكمّل
  static DateTime? _listenStart;

  /// بيحدّث عدّاد «بتسمع من» والإيقاف التلقائي كل ثانية، والبث شغال بس
  Timer? _ticker;

  // الحركات كلها بتشتغل والبث شغال بس، وبتقف أول ما يقف (عشان البطارية)
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(seconds: 40));
  late final AnimationController _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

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
    _ticker?.cancel();
    _pulse.dispose();
    _spin.dispose();
    _wave.dispose();
    super.dispose();
  }

  Future<void> _play(RadioStation st) async {
    HapticFeedback.mediumImpact();
    final audio = KashefAudio.instance;
    AppScope.of(context).prefs.setString('radio_station', st.id);
    setState(() {
      if (_currentId != st.id) _listenStart = null;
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
    HapticFeedback.mediumImpact();
    await KashefAudio.instance?.stop();
    RadioSleepTimer.cancel();
    Analytics.action('radio', 'stop');
    if (mounted) {
      setState(() {
        _currentId = null;
        _listenStart = null;
      });
    }
  }

  void _select(RadioStation st) {
    if (st.id == _selectedId) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedId = st.id);
    // لو الإذاعة شغالة، اختيار محطة تانية بيشغّلها على طول
    if (_currentId != null) _play(st);
  }

  void _setSleep(int? minutes) {
    HapticFeedback.selectionClick();
    if (minutes == null) {
      RadioSleepTimer.cancel();
    } else {
      RadioSleepTimer.start(minutes);
      Analytics.action('radio', 'sleep_$minutes');
    }
  }

  /// بنشغّل الحركات والعدّاد مع البث، ونوقفهم معاه
  void _syncMotion(bool playing) {
    if (playing) {
      _listenStart ??= DateTime.now();
      if (!_pulse.isAnimating) _pulse.repeat();
      if (!_spin.isAnimating) _spin.repeat();
      if (!_wave.isAnimating) _wave.repeat();
      _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      if (_pulse.isAnimating) _pulse.stop();
      if (_spin.isAnimating) _spin.stop();
      if (_wave.isAnimating) _wave.stop();
      _ticker?.cancel();
      _ticker = null;
    }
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
            colors: dark
                ? const [AppColors.greenDark, Colors.black]
                : const [Color(0xFF237049), AppColors.green, AppColors.greenDark],
          ),
        ),
        child: Stack(children: [
          // زخرفة نجوم خفيفة في الخلفية
          const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _PatternPainter()))),
          SafeArea(
            child: StreamBuilder<PlayerState>(
              stream: audio?.state,
              builder: (context, snap) {
                final active = _currentId == st.id;
                final ps = snap.data;
                final loading = active &&
                    !_failed &&
                    (ps?.processingState == ProcessingState.loading ||
                        ps?.processingState == ProcessingState.buffering);
                final playing = active && !_failed && (ps?.playing ?? false) && !loading;
                _syncMotion(playing);
                return LayoutBuilder(
                  builder: (context, box) => ScrollConfiguration(
                    // الصفحة بتتمرر بس على الشاشات الصغيرة، فمش محتاجين شريط تمرير ظاهر
                    behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                          child: Column(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                            if (stations.length > 1) _stationPicker(stations),
                            const SizedBox(height: 8),
                            _artwork(st, playing, loading,
                                math.min(300, math.min(box.maxWidth * 0.72, box.maxHeight * 0.3))),
                            const SizedBox(height: 12),
                            _equalizer(playing),
                            const SizedBox(height: 16),
                            _liveBadge(playing),
                            const SizedBox(height: 12),
                            Text(
                              S.isAr ? st.nameAr : st.nameEn,
                              key: const ValueKey('radio_station_name'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 8),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 300),
                              child: Text(
                                S.t(loading
                                    ? 'radio_loading'
                                    : playing
                                        ? 'radio_background_hint'
                                        : 'radio_tap_to_listen'),
                                key: ValueKey('radio_status_${loading ? 'l' : playing ? 'p' : 's'}'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.goldLight, fontSize: 14, height: 1.5),
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              child: playing ? _listening() : const SizedBox(width: double.infinity),
                            ),
                            const SizedBox(height: 22),
                            _bigButton(st, playing: playing, loading: loading),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              child: playing ? _sleepRow() : const SizedBox(width: double.infinity),
                            ),
                            if (_failed)
                              Card(
                                margin: const EdgeInsets.only(top: 24),
                                child: OfflineMessage(messageKey: 'offline_radio', onRetry: () => _play(st)),
                              ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ]),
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

  /// الشعار: دواير بتنبض، ونجمة ثمانية دهبي بتلف، والدايرة اللي في النص بتتنفّس.
  /// الشعار كله زرار: دوسة بتشغّل أو بتوقف.
  Widget _artwork(RadioStation st, bool playing, bool loading, double size) => SizedBox(
        key: const ValueKey('radio_artwork'),
        width: size,
        height: size,
        child: AnimatedBuilder(
          animation: Listenable.merge([_pulse, _spin]),
          builder: (context, _) {
            final breathe = playing ? 1 + 0.035 * math.sin(_pulse.value * 2 * math.pi) : 1.0;
            final core = size * 0.56;
            return Stack(alignment: Alignment.center, children: [
              Positioned.fill(child: CustomPaint(painter: _PulsePainter(playing ? _pulse.value : null))),
              Transform.rotate(
                angle: _spin.value * 2 * math.pi,
                child: SizedBox.square(
                  dimension: size * 0.84,
                  child: CustomPaint(painter: _StarRingPainter(bright: playing)),
                ),
              ),
              Transform.scale(
                scale: breathe,
                child: Semantics(
                  button: true,
                  label: playing ? S.t('radio_stop') : S.t('radio_play'),
                  child: Material(
                    key: const ValueKey('radio_artwork_tap'),
                    type: MaterialType.transparency,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      width: core,
                      height: core,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(colors: [Color(0xFF2A7A50), AppColors.greenDark]),
                        border: Border.all(color: playing ? AppColors.goldLight : AppColors.gold, width: 3),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        splashColor: AppColors.gold.withValues(alpha: 0.3),
                        onTap: loading ? null : () => playing ? _stop() : _play(st),
                        child: Padding(
                          padding: EdgeInsets.all(core * 0.14),
                          child: FittedBox(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.radio_rounded, color: AppColors.goldLight, size: core * 0.26),
                              const SizedBox(height: 4),
                              Text(
                                S.t('radio_brand'),
                                textAlign: TextAlign.center,
                                textDirection: TextDirection.rtl,
                                style: TextStyle(
                                    fontFamily: quranFont,
                                    color: AppColors.goldLight,
                                    fontSize: core * 0.12,
                                    height: 1.6),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      );

  /// موجات الصوت: أعمدة دهبي بتطلع وتنزل والبث شغال، ونقط ساكتة وهو واقف
  Widget _equalizer(bool playing) => SizedBox(
        key: const ValueKey('radio_eq'),
        height: 36,
        child: AnimatedBuilder(
          animation: _wave,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 13; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: 4,
                  height: playing ? barHeight(i, _wave.value) : 4,
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: playing ? 0.95 : 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _liveBadge(bool playing) => AnimatedContainer(
        key: const ValueKey('radio_live'),
        duration: const Duration(milliseconds: 400),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: playing ? Colors.red.shade700 : Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          boxShadow: playing ? [BoxShadow(color: Colors.red.withValues(alpha: 0.45), blurRadius: 14)] : const [],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => Opacity(
              opacity: playing ? 0.35 + 0.65 * (0.5 + 0.5 * math.cos(_pulse.value * 4 * math.pi)) : 1,
              child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: playing ? Colors.white : Colors.white54, shape: BoxShape.circle)),
            ),
          ),
          const SizedBox(width: 6),
          Text(S.t('f_radio_sub'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
        ]),
      );

  /// «بتسمع من 12:05»
  Widget _listening() {
    final start = _listenStart;
    final d = start == null ? Duration.zero : DateTime.now().difference(start);
    return Padding(
      key: const ValueKey('radio_listening'),
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.headphones_rounded, color: AppColors.goldLight, size: 16),
          const SizedBox(width: 6),
          Text('${S.t('radio_listening')} ${formatClock(d)}',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
        ]),
      ),
    );
  }

  Widget _bigButton(RadioStation st, {required bool playing, required bool loading}) => AnimatedContainer(
        duration: const Duration(milliseconds: 400),
        width: 88,
        height: 88,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: playing ? AppColors.gold.withValues(alpha: 0.55) : Colors.black.withValues(alpha: 0.3),
              blurRadius: playing ? 28 : 12,
              spreadRadius: playing ? 2 : 0,
            ),
          ],
        ),
        child: loading
            ? const Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(color: AppColors.gold, strokeWidth: 3),
              )
            : IconButton.filled(
                key: const ValueKey('radio_toggle'),
                tooltip: playing ? S.t('radio_stop') : S.t('radio_play'),
                style: IconButton.styleFrom(backgroundColor: AppColors.gold),
                iconSize: 48,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  transitionBuilder: (child, a) => ScaleTransition(
                    scale: a,
                    child: RotationTransition(turns: Tween(begin: 0.75, end: 1.0).animate(a), child: child),
                  ),
                  child: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                      key: ValueKey(playing), color: AppColors.greenDark),
                ),
                onPressed: () => playing ? _stop() : _play(st),
              ),
      );

  /// «إيقاف تلقائي بعد: 15 دقيقة / 30 دقيقة / ساعة»، ولما يتفعّل بيعرض الوقت الباقي
  Widget _sleepRow() => ValueListenableBuilder<DateTime?>(
        valueListenable: RadioSleepTimer.endsAt,
        builder: (context, ends, _) {
          final left = ends?.difference(DateTime.now());
          return Padding(
            key: const ValueKey('radio_sleep'),
            padding: const EdgeInsets.only(top: 22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.bedtime_rounded, color: AppColors.goldLight, size: 16),
                const SizedBox(width: 6),
                Text(
                  left == null
                      ? S.t('radio_sleep')
                      : '${S.t('radio_sleep_left')} ${formatClock(left.isNegative ? Duration.zero : left)}',
                  style: const TextStyle(
                      color: Colors.white70, fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]),
                ),
              ]),
              const SizedBox(height: 10),
              Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                for (final m in RadioSleepTimer.options)
                  _pill(
                    key: ValueKey('radio_sleep_$m'),
                    label: S.t('radio_sleep_$m'),
                    selected: ends != null && RadioSleepTimer.minutes == m,
                    onTap: () => _setSleep(m),
                  ),
                if (ends != null)
                  _pill(
                    key: const ValueKey('radio_sleep_off'),
                    label: S.t('radio_sleep_cancel'),
                    icon: Icons.close_rounded,
                    selected: false,
                    onTap: () => _setSleep(null),
                  ),
              ]),
            ]),
          );
        },
      );

  Widget _pill({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
  }) =>
      Material(
        key: key,
        color: selected ? AppColors.gold : Colors.white.withValues(alpha: 0.1),
        shape: StadiumBorder(side: BorderSide(color: AppColors.gold.withValues(alpha: selected ? 1 : 0.6))),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              if (icon != null) ...[
                Icon(icon, size: 15, color: selected ? AppColors.greenDark : Colors.white),
                const SizedBox(width: 4),
              ],
              Text(label,
                  style: TextStyle(
                      color: selected ? AppColors.greenDark : Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
        ),
      );
}

/// «5:07» أو «1:02:09»
String formatClock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// ارتفاع كل عمود في موجات الصوت: موجتين بسرعات مختلفة، وأعلى في النص زي شكل الصوت.
/// بيرجع رقم بين 6 و 34 دايمًا (أقل من ارتفاع الصف) عشان مايحصلش overflow.
double barHeight(int i, double t) {
  final center = 1 - ((i - 6).abs() / 7);
  final a = math.sin(2 * math.pi * (t * 2 + i * 0.37)).abs();
  final b = math.sin(2 * math.pi * (t * 3 + i * 0.61)).abs();
  return 6 + 28 * (0.35 + 0.65 * center) * (0.55 * a + 0.45 * b);
}

/// تلات دواير بتكبر وتختفي من حوالين الشعار، ولو مش شغالة دايرة ثابتة خفيفة
class _PulsePainter extends CustomPainter {
  final double? t;
  const _PulsePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final inner = size.width * 0.3;
    final outer = size.width * 0.5;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final t = this.t;
    if (t == null) {
      paint.color = AppColors.gold.withValues(alpha: 0.18);
      canvas.drawCircle(c, outer * 0.97, paint);
      return;
    }
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      paint.color = AppColors.gold.withValues(alpha: (1 - p) * 0.6);
      canvas.drawCircle(c, inner + (outer - inner) * p, paint);
    }
  }

  @override
  bool shouldRepaint(_PulsePainter old) => old.t != t;
}

/// نجمة ثمانية (مربعين فوق بعض)
Path _star8(Offset c, double r) {
  final path = Path();
  for (final turn in [0.0, math.pi / 4]) {
    for (var k = 0; k < 4; k++) {
      final a = turn + k * math.pi / 2;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
  }
  return path;
}

/// نجمة ثمانية دهبي ودايرة نقط حواليها: زخرفة إسلامية بسيطة بتلف والبث شغال
class _StarRingPainter extends CustomPainter {
  final bool bright;
  const _StarRingPainter({required this.bright});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = AppColors.gold.withValues(alpha: bright ? 0.75 : 0.4);
    canvas.drawPath(_star8(c, r * 0.86), line);
    final dot = Paint()..color = AppColors.goldLight.withValues(alpha: bright ? 0.9 : 0.45);
    for (var k = 0; k < 32; k++) {
      final a = k * 2 * math.pi / 32;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r * 0.97, k.isEven ? 2.2 : 1.2, dot);
    }
  }

  @override
  bool shouldRepaint(_StarRingPainter old) => old.bright != bright;
}

/// نجوم ثمانية صغيرة باهتة على شكل شبكة في الخلفية
class _PatternPainter extends CustomPainter {
  const _PatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.045);
    const step = 72.0;
    var row = 0;
    for (var y = 0.0; y < size.height + step; y += step, row++) {
      for (var x = row.isEven ? 0.0 : step / 2; x < size.width + step; x += step) {
        canvas.drawPath(_star8(Offset(x, y), 14), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PatternPainter old) => false;
}
