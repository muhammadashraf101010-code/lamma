// ============================================================
// لمّة — الخلفية الحية: نفس طبقات نسخة الويب بالحرف:
// شبكة تدرجات دافية (.bg-mesh) + فقاعات بنية ضبابية بتتحرك +
// توهج مدفأة بيتنفس تحت (.fire-glow) + شرر دافي بيطفو (.embers).
// رسم واحد بـ CustomPainter فوق اللون الأساسي #251a11.
// ============================================================
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class LammaBackground extends StatefulWidget {
  const LammaBackground({super.key});

  @override
  State<LammaBackground> createState() => _LammaBackgroundState();
}

class _LammaBackgroundState extends State<LammaBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // احترام تقليل الحركة زي الويب (prefers-reduced-motion):
    // الخلفية بتترسم ثابتة من غير أي حركة.
    if (MediaQuery.of(context).disableAnimations) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) => CustomPaint(
            size: Size.infinite,
            painter: _BgPainter(_ctrl.value * 16),
          ),
        ),
      ),
    );
  }
}

/// توليد شبه عشوائي ثابت لكل عنصر (نفس فكرة أرقام الويب العشوائية
/// بس ثابتة عشان الرسم ما يقفزش بين الإطارات).
double _frac(int seed) => ((seed * 2654435761) % 1000) / 1000.0;

class _BgPainter extends CustomPainter {
  _BgPainter(this.t);

  /// الزمن بالثواني (0..16 بيلف).
  final double t;

  void _disc(
    Canvas canvas,
    Offset center,
    double radius,
    Color color, {
    double stop = 0.6,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color, color.withValues(alpha: 0)],
        stops: [0, stop],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // اللون الأساسي --bg
    canvas.drawRect(Offset.zero & size, Paint()..color = LammaColors.calm.bg);

    // ---- شبكة الويب: 4 تدرجات شعاعية فوق الأساس ----
    _disc(
      canvas,
      Offset(w * 0.85, 0),
      w * 0.6,
      const Color(0x14DEC288),
    ); // rgba(222,194,136,0.08)
    _disc(
      canvas,
      Offset(w * 0.10, h * 0.15),
      w * 0.55,
      const Color(0x337A4A16),
    ); // rgba(122,74,22,0.20)
    _disc(
      canvas,
      Offset(w * 0.50, h),
      w * 0.5,
      const Color(0x14B08D4F),
    ); // rgba(176,141,79,0.08)
    _disc(
      canvas,
      Offset(w * 0.90, h * 0.85),
      w * 0.4,
      const Color(0x14357A6B),
    ); // rgba(53,122,107,0.08)

    // ---- الفقاعات الضبابية الثلاث (blur 70 في الويب = تدرج ناعم) ----
    double drift(int i) => 23 + 23 * sin(t * 2 * pi / 16 + i * 2.1);
    _disc(
      canvas,
      Offset(w - 110 + 14, 90 + drift(0)),
      190,
      const Color(0x477A4A16),
      stop: 1,
    ); // #7a4a16 بشفافية 0.28
    _disc(
      canvas,
      Offset(130, h - 110 + drift(1)),
      150,
      const Color(0x474A2C10),
      stop: 1,
    ); // #4a2c10 بشفافية 0.28
    _disc(
      canvas,
      Offset(w * 0.45, h * 0.72 + drift(2)),
      115,
      const Color(0x26B57E2C),
      stop: 1,
    ); // #b57e2c بشفافية 0.15

    // ---- توهج المدفأة تحت: بيتنفس (5.5s) ----
    final breathe = 0.5 + 0.5 * sin(t * 2 * pi / 5.5);
    final glowOpacity = 0.35 + 0.25 * breathe; // 0.35 → 0.6 زي الويب
    final glowCenter = Offset(w / 2, h + h * 0.22);
    final glowRect = Rect.fromCenter(
      center: glowCenter,
      width: w * 1.3 * (1 + 0.05 * breathe),
      height: h * 0.55 * (1 + 0.05 * breathe),
    );
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFF0AA5A).withValues(alpha: 0.10 * glowOpacity / 0.6),
          const Color(0xFFBE6E37).withValues(alpha: 0.05 * glowOpacity / 0.6),
          const Color(0xFFBE6E37).withValues(alpha: 0),
        ],
        stops: const [0, 0.45, 0.7],
      ).createShader(glowRect);
    canvas.save();
    canvas.translate(glowCenter.dx, glowCenter.dy);
    canvas.scale(1, glowRect.height / glowRect.width);
    canvas.translate(-glowCenter.dx, -glowCenter.dy);
    canvas.drawCircle(glowCenter, glowRect.width / 2, glowPaint);
    canvas.restore();

    // ---- الشرر الطافي: 9 نقط #dfae62 بتطلع لفوق ----
    for (var i = 0; i < 9; i++) {
      final dur = 11 + _frac(i + 3) * 9;
      final progress = ((t + _frac(i + 11) * 14) % dur) / dur;
      final x =
          w * (0.05 + _frac(i + 23) * 0.9) +
          sin(progress * 5 + i) * 12 +
          _frac(i + 31) * 46 -
          23;
      final y = h + 14 - progress * (h * 1.04 + 14);
      final fadeIn = (progress / 0.12).clamp(0, 1);
      final fadeOut = ((1 - progress) / 0.2).clamp(0, 1);
      final base = 0.25 + _frac(i + 41) * 0.4;
      final a = (base * fadeIn * fadeOut).clamp(0, 1).toDouble();
      if (a <= 0.01) continue;
      final center = Offset(x, y);
      canvas.drawCircle(
        center,
        6,
        Paint()
          ..color = const Color(0xFFDFAE62).withValues(alpha: a * 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(
        center,
        2.5,
        Paint()..color = const Color(0xFFDFAE62).withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(_BgPainter oldDelegate) => oldDelegate.t != t;
}
