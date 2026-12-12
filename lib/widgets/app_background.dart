import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// خلفية التطبيق كله: لون عاجي دافي (أو أخضر غامق في الوضع الليلي) عليه نقشة
/// نجوم ثمانية دهبي باهتة، بتخفّ كل ما ننزل لتحت عشان الكلام يفضل واضح.
/// بتتحط ورا كل صفحة من [AppPageTransitions]، فكل صفحة ليها خلفيتها وقت الانتقال.
class AppBackground extends StatelessWidget {
  final Widget child;
  const AppBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? AppColors.bgDark : AppColors.bgLight;
    return DecoratedBox(
      key: const ValueKey('app_background'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark ? AppColors.bgDarkGradient : AppColors.bgLightGradient,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: _GirihPainter(dark: dark, fadeTo: base)),
            ),
          ),
          // نور أخضر خفيف من فوق، زي قبة
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -1.25),
                    radius: 1.1,
                    colors: [
                      (dark ? AppColors.goldLight : AppColors.green).withValues(alpha: dark ? 0.07 : 0.08),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// بيحط [AppBackground] ورا كل صفحة جوه انتقال الصفحات العادي بتاع المنصة،
/// عشان الصفحة اللي داخلة ماتبانش شفافة فوق اللي قبلها.
class AppPageTransitions extends PageTransitionsBuilder {
  final PageTransitionsBuilder inner;
  const AppPageTransitions(this.inner);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    return inner.buildTransitions(route, context, animation, secondaryAnimation, AppBackground(child: child));
  }
}

/// شبكة نجوم ثمانية (زي ربع الحزب) متوصّلة بخطوط رفيعة، وكل ما ننزل بتخفّ
class _GirihPainter extends CustomPainter {
  final bool dark;
  final Color fadeTo;
  const _GirihPainter({required this.dark, required this.fadeTo});

  static const step = 68.0;

  @override
  void paint(Canvas canvas, Size size) {
    final gold = dark ? AppColors.goldLight : AppColors.gold;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gold.withValues(alpha: dark ? 0.13 : 0.26);
    final thin = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = gold.withValues(alpha: dark ? 0.08 : 0.16);
    final dot = Paint()..color = gold.withValues(alpha: dark ? 0.12 : 0.22);

    const r = 15.0;
    // الشبكة متوسّطة في عرض الشاشة عشان تبان متناسقة على أي موبايل
    final cols = (size.width / step).ceil() + 2;
    final x0 = (size.width - (cols - 1) * step) / 2;
    for (var y = 0.0, row = 0; y < size.height + step; y += step, row++) {
      for (var i = -1; i < cols; i++) {
        final c = Offset(x0 + i * step, y);
        canvas.drawPath(_star8(c, r), line);
        canvas.drawCircle(c, r * 0.42, thin);
        // خطوط من أطراف النجمة لنص المسافة بينها وبين اللي جنبها: بتعمل مثمّنات بين النجوم
        for (var k = 0; k < 4; k++) {
          final a = k * math.pi / 2;
          final dir = Offset(math.cos(a), math.sin(a));
          canvas.drawLine(c + dir * r, c + dir * (step / 2 - 4), thin);
        }
        // نقطة في نص كل مربع
        canvas.drawCircle(c + const Offset(step / 2, step / 2), 1.6, dot);
      }
    }

    // تلاشي لتحت: النقشة واضحة فوق وبتختفي تحت عشان القوائم الطويلة
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [fadeTo.withValues(alpha: 0), fadeTo.withValues(alpha: 0.25), fadeTo.withValues(alpha: 0.6)],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GirihPainter old) => old.dark != dark || old.fadeTo != fadeTo;
}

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
