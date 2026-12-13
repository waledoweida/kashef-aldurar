import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../l10n/strings.dart';
import '../prayer/location.dart';
import '../prayer/prayer_settings.dart';
import '../services/analytics.dart';
import '../theme.dart';
import 'qibla.dart';

/// القبلة: دايرة بوصلة بتلف مع الموبايل، والكعبة عليها في اتجاهها الحقيقي.
/// السهم اللي فوق هو اتجاه الموبايل؛ لما الكعبة توصل تحته الدايرة بتخضرّ والموبايل يهتز.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

/// الرقم وبعده علامة الدرجة. علامة الاتجاه (LRM) بتخلّي ° تفضل بعد الرقم جوه الكلام العربي
String degrees(Object n) => '\u200E$n°\u200E';

/// فرق الدرجات اللي بنعتبره «في اتجاه القبلة»
const facingTolerance = 3.0;

/// بعد ما توصل للقبلة، مانقولش إنك خرجت منها غير لما تبعد أكتر من كده،
/// عشان رعشة الإيد حوالين الحد ماتخليش الموبايل يهتز كل شوية
const leaveTolerance = 6.0;

enum _Status { waiting, live, noSensor }

class _QiblaScreenState extends State<QiblaScreen> with WidgetsBindingObserver {
  PrayerSettings? _prayer;
  StreamSubscription<CompassReading>? _sub;
  _Status _status = _Status.waiting;

  /// الاتجاه بعد التنعيم، من غير لفّ عند 360 عشان الدايرة ماتلفّش لفّة كاملة وهي بتعدّي الشمال
  double? _unwrapped;
  int _accuracy = 3;
  bool _wasFacing = false;
  bool _locating = false;
  (double, double)? _listeningAt;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_prayer == null) {
      _prayer = AppScope.of(context).prayer;
      _prayer!.addListener(_onPlace);
      WidgetsBinding.instance.addObserver(this);
      _listen();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _prayer?.removeListener(_onPlace);
    _sub?.cancel();
    super.dispose();
  }

  /// الحساسات بتقف أول ما التطبيق يروح في الخلفية أو الشاشة تتقفل عشان البطارية، وترجع لما يرجع
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_sub == null) _listen();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _sub?.cancel();
      _sub = null;
    }
  }

  void _onPlace() {
    if (!mounted) return;
    final p = _prayer!;
    // المكان اتغيّر: نعيد تشغيل البوصلة عشان تصحيح الانحراف المغناطيسي يبقى للمكان الجديد
    if (_listeningAt != (p.lat, p.lng)) _listen();
    setState(() {});
  }

  void _listen() {
    _sub?.cancel();
    final p = _prayer!;
    _listeningAt = (p.lat, p.lng);
    _sub = Compass.stream(p.lat, p.lng).listen(_onReading, onError: (_) {
      if (mounted) setState(() => _status = _Status.noSensor);
    });
  }

  void _onReading(CompassReading r) {
    if (!mounted) return;
    final prev = _unwrapped;
    // تنعيم بسيط: الإبرة تمشي بهدوء من غير رعشة، ومن غير تأخير يحسّ بيه المستخدم
    final next = prev == null ? r.heading : prev + turnBy(prev, r.heading) * 0.25;
    final off = turnBy(next, _qibla).abs();
    final facing = _wasFacing ? off <= leaveTolerance : off <= facingTolerance;
    if (facing && !_wasFacing) {
      HapticFeedback.mediumImpact();
      Analytics.action('qibla', 'found');
    }
    setState(() {
      _unwrapped = next;
      _accuracy = r.accuracy;
      _wasFacing = facing;
      _status = _Status.live;
    });
  }

  double get _qibla => qiblaBearing(_prayer!.lat, _prayer!.lng);

  Future<void> _locate() async {
    setState(() => _locating = true);
    final err = await detectLocation(_prayer!);
    if (!mounted) return;
    setState(() => _locating = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? S.t('qibla_located'))));
  }

  @override
  Widget build(BuildContext context) {
    final p = _prayer!;
    final qibla = _qibla;
    final live = _status == _Status.live;
    final heading = live ? _unwrapped! : 0.0;
    final turn = turnBy(heading, qibla);
    final facing = live && _wasFacing;
    return Scaffold(
      appBar: AppBar(title: Text(S.t('f_qibla'))),
      body: ListView(
        key: const ValueKey('qibla_list'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _Guide(status: _status, facing: facing, turn: turn, qibla: qibla),
          const SizedBox(height: 12),
          if (live && _accuracy <= 1) ...[
            _Calibrate(),
            const SizedBox(height: 12),
          ],
          Center(
            child: LayoutBuilder(builder: (context, c) {
              final size = math.min(c.maxWidth, 340.0);
              return SizedBox(
                width: size,
                height: size + 18,
                child: Stack(alignment: Alignment.topCenter, children: [
                  Positioned(
                    top: 18,
                    child: SizedBox(
                      width: size,
                      height: size,
                      child: CustomPaint(
                        key: const ValueKey('qibla_dial'),
                        painter: _DialPainter(
                          rotation: -heading,
                          qibla: qibla,
                          facing: facing,
                          dark: Theme.of(context).brightness == Brightness.dark,
                          labels: S.isAr ? const ['ش', 'ق', 'ج', 'غ'] : const ['N', 'E', 'S', 'W'],
                          font: DefaultTextStyle.of(context).style.fontFamily,
                        ),
                      ),
                    ),
                  ),
                  // سهم ثابت فوق: ده اتجاه الموبايل
                  Icon(Icons.arrow_drop_down_rounded, size: 44, color: facing ? AppColors.green : AppColors.gold),
                ]),
              );
            }),
          ),
          Center(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(
                    text: degrees(live ? (heading % 360).round() : qibla.round()),
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: facing ? AppColors.green : null)),
                TextSpan(
                    text: '  ${S.t(live ? 'qibla_your_heading' : 'qibla_bearing')}',
                    style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
              ]),
              key: const ValueKey('qibla_center'),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _Fact(
              keyName: 'qibla_bearing',
              icon: Icons.explore_rounded,
              label: S.t('qibla_bearing'),
              value: degrees(qibla.toStringAsFixed(1)),
              sub: '${S.t('qibla_from_north')} • ${S.t('qibla_dir_${compassPoint(qibla)}')}',
            ),
            _Fact(
              keyName: 'qibla_distance',
              icon: Icons.route_rounded,
              label: S.t('qibla_distance'),
              value: _km(distanceToKaabaKm(p.lat, p.lng)),
              sub: S.t('qibla_km'),
            ),
          ]),
          const SizedBox(height: 8),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 3),
            child: ListTile(
              leading: const Icon(Icons.place_rounded, color: AppColors.gold),
              title: Text(p.placeName, key: const ValueKey('qibla_place')),
              subtitle: Text(S.t('qibla_place')),
              trailing: _locating
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton.icon(
                      key: const ValueKey('qibla_locate'),
                      onPressed: _locate,
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: Text(S.t('qibla_update')),
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(S.t('qibla_tip'), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ),
          ]),
        ],
      ),
    );
  }

  static String _km(double km) {
    final s = km.round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }
}

/// السطر اللي فوق: في اتجاه القبلة، أو لف يمين/شمال كام درجة، أو مفيش بوصلة
class _Guide extends StatelessWidget {
  final _Status status;
  final bool facing;
  final double turn;
  final double qibla;
  const _Guide({required this.status, required this.facing, required this.turn, required this.qibla});

  @override
  Widget build(BuildContext context) {
    final (text, icon, color) = switch (status) {
      _Status.waiting => (S.t('qibla_waiting'), Icons.explore_rounded, AppColors.textMuted),
      _Status.noSensor => (
          S.t('qibla_no_sensor').replaceAll('{dir}', S.t('qibla_dir_${compassPoint(qibla)}')),
          Icons.explore_off_rounded,
          AppColors.gold
        ),
      _ when facing => (S.t('qibla_facing'), Icons.check_circle_rounded, AppColors.green),
      _ => (
          '${S.t(turn > 0 ? 'qibla_turn_right' : 'qibla_turn_left')} ${degrees(turn.abs().round())}',
          turn > 0 ? Icons.rotate_right_rounded : Icons.rotate_left_rounded,
          AppColors.gold
        ),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(cardRadius),
        color: color.withValues(alpha: facing ? 0.16 : 0.10),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(children: [
        Icon(icon, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              key: const ValueKey('qibla_guide'),
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: status == _Status.noSensor ? 14 : 17)),
        ),
      ]),
    );
  }
}

class _Calibrate extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('qibla_calibrate'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: Colors.orange.withValues(alpha: 0.12),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.5)),
      ),
      child: Row(children: [
        const Icon(Icons.all_inclusive_rounded, color: Colors.orange),
        const SizedBox(width: 10),
        Expanded(child: Text(S.t('qibla_calibrate'), style: const TextStyle(fontSize: 13))),
      ]),
    );
  }
}

class _Fact extends StatelessWidget {
  final String keyName;
  final IconData icon;
  final String label, value, sub;
  const _Fact({required this.keyName, required this.icon, required this.label, required this.value, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(children: [
            Icon(icon, color: AppColors.gold, size: 20),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            FittedBox(
              child: Text(value,
                  key: ValueKey(keyName), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            ),
            Text(sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
          ]),
        ),
      ),
    );
  }
}

/// دايرة البوصلة: علامة كل 5 درجات، ورقم كل 30، والاتجاهات الأربعة، والكعبة على حرف الدايرة
/// وخط دهبي من النص ليها. الدايرة كلها بتلف بعكس اتجاه الموبايل.
class _DialPainter extends CustomPainter {
  final double rotation;
  final double qibla;
  final bool facing;
  final bool dark;
  final List<String> labels;
  final String? font;
  _DialPainter(
      {required this.rotation,
      required this.qibla,
      required this.facing,
      required this.dark,
      required this.labels,
      this.font});

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ink = dark ? const Color(0xFFF3ECDA) : const Color(0xFF1A2A22);
    final accent = facing ? AppColors.green : AppColors.gold;

    // الخلفية: دايرة ورقية بإطارين
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
                colors:
                    dark ? const [Color(0xFF1E2A36), Color(0xFF111A23)] : const [Color(0xFFFFFCF3), Color(0xFFF3EAD3)])
            .createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
        c,
        r - 1.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = accent);
    canvas.drawCircle(
        c,
        r - 8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = accent.withValues(alpha: 0.5));

    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(rotation * math.pi / 180);

    final tick = Paint()..strokeCap = StrokeCap.round;
    for (var d = 0; d < 360; d += 5) {
      final major = d % 30 == 0;
      final a = d * math.pi / 180;
      final dir = Offset(math.sin(a), -math.cos(a));
      tick
        ..color = ink.withValues(alpha: major ? 0.8 : 0.35)
        ..strokeWidth = major ? 2 : 1;
      canvas.drawLine(dir * (r - 12), dir * (r - (major ? 26 : 19)), tick);
      if (major && d % 90 != 0) {
        _text(canvas, '$d', dir * (r - 40), 11, ink.withValues(alpha: 0.6), FontWeight.w600);
      }
    }
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2;
      final dir = Offset(math.sin(a), -math.cos(a));
      _text(canvas, labels[i], dir * (r - 44), i == 0 ? 22 : 18, i == 0 ? Colors.red.shade700 : ink, FontWeight.w900);
    }

    // الخط للكعبة
    final qa = qibla * math.pi / 180;
    final qdir = Offset(math.sin(qa), -math.cos(qa));
    canvas.drawLine(
        qdir * 20,
        qdir * (r - 62),
        Paint()
          ..color = accent
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round);
    // الكعبة: مكعب أسود بحزام دهبي، واقف معتدل مهما الدايرة لفّت
    canvas.save();
    canvas.translate(qdir.dx * (r - 44), qdir.dy * (r - 44));
    canvas.rotate(-rotation * math.pi / 180);
    final box = Rect.fromCenter(center: Offset.zero, width: 26, height: 26);
    canvas.drawRRect(RRect.fromRectAndRadius(box.inflate(3), const Radius.circular(6)),
        Paint()..color = accent.withValues(alpha: 0.35));
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(3)), Paint()..color = const Color(0xFF111111));
    canvas.drawRect(Rect.fromLTWH(box.left, box.top + 6, box.width, 4), Paint()..color = AppColors.gold);
    canvas.restore();

    canvas.restore();
    // النقطة اللي في النص
    canvas.drawCircle(c, 6, Paint()..color = accent);
  }

  void _text(Canvas canvas, String s, Offset at, double size, Color color, FontWeight w) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: font, fontSize: size, color: color, fontWeight: w)),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(-rotation * math.pi / 180);
    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.rotation != rotation || old.qibla != qibla || old.facing != facing || old.dark != dark;
}
