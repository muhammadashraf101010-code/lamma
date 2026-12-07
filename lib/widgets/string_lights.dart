// ============================================================
// لمّة — لمبات دافية بتلمع بهدوء فوق الشاشات (لمسة حية خفيفة)
// رسم خفيف بـ CustomPainter من غير أي صور أو أصول خارجية.
// ============================================================
import 'dart:math';

import 'package:material_ui/material_ui.dart';

class StringLights extends StatefulWidget {
  const StringLights({super.key, this.height = 46});

  final double height;

  @override
  State<StringLights> createState() => _StringLightsState();
}

class _StringLightsState extends State<StringLights>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (context, _) =>
              CustomPaint(painter: _LightsPainter(_ctrl.value * 2 * pi)),
        ),
      ),
    );
  }
}

class _LightsPainter extends CustomPainter {
  _LightsPainter(this.phase);

  final double phase;

  static const _bulbColors = [
    Color(0xFFFFD98A),
    Color(0xFFFFC98A),
    Color(0xFFFFE9BD),
    Color(0xFFF6C87C),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final n = max(7, min(15, (size.width / 64).floor()));
    final wire = Paint()
      ..color = const Color(0xFF6B4E33).withValues(alpha: 0.8)
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < n; i++) {
      final x = (i + 0.5) * (size.width / n);
      final drop = 8.0 + (i % 3) * 8.0 + (i % 2) * 3.0;
      // سلك صغير نازل من فوق
      final path = Path()
        ..moveTo(x - size.width / n / 2, -2)
        ..quadraticBezierTo(x, drop + 10, x + size.width / n / 2, -2);
      canvas.drawPath(path, wire);
      canvas.drawLine(Offset(x, drop * 0.45), Offset(x, drop), wire);

      final twinkle = 0.55 + 0.45 * sin(phase * 1.6 + i * 1.7);
      final color = _bulbColors[i % _bulbColors.length];
      final center = Offset(x, drop + 5);
      // توهج هادي حوالين اللمبة
      final glow = Paint()
        ..color = color.withValues(alpha: 0.16 * twinkle)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
      canvas.drawCircle(center, 11, glow);
      final bulb = Paint()
        ..color = color.withValues(alpha: 0.55 + 0.4 * twinkle);
      canvas.drawCircle(center, 3.6, bulb);
    }
  }

  @override
  bool shouldRepaint(_LightsPainter oldDelegate) => oldDelegate.phase != phase;
}
