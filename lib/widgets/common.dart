// ============================================================
// لمّة — عناصر واجهة مشتركة: أفاتار، عدّاد نقط متحرك، تقليب 3D
// ============================================================
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// كرة الأفاتار: لون اللاعب + رمزه (نفس شكل نسخة الويب).
class AvatarBall extends StatelessWidget {
  const AvatarBall({
    super.key,
    required this.emoji,
    required this.colorHex,
    this.size = 44,
    this.ring = false,
  });

  final String emoji;
  final String colorHex;
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final c = context.lamma;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hexColor(colorHex),
        border: ring ? Border.all(color: c.gold, width: 2.4) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: TextStyle(fontSize: size * 0.52)),
    );
  }
}

/// رقم بيعدّ تصاعديًا من قيمته اللي فاتت (نفس عدّ الويب 650ms).
class CountUpText extends StatefulWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 650),
  });

  final int value;
  final TextStyle? style;
  final Duration duration;

  @override
  State<CountUpText> createState() => _CountUpTextState();
}

class _CountUpTextState extends State<CountUpText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _from = 0;
  int _shown = 0;

  @override
  void initState() {
    super.initState();
    _shown = widget.value;
    _from = widget.value;
    _ctrl = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(() {
        final k = Curves.easeOutCubic.transform(_ctrl.value);
        setState(() {
          _shown = (_from + (widget.value - _from) * k).round();
        });
      });
  }

  @override
  void didUpdateWidget(CountUpText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _from = _shown;
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text('$_shown', style: widget.style);
}

/// عنصر بيظهر بتقليبة 3D خفيفة (لكشف الإجابة الصح).
class FlipIn extends StatefulWidget {
  const FlipIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  State<FlipIn> createState() => _FlipInState();
}

class _FlipInState extends State<FlipIn> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    Future<void>.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_ctrl.value);
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY((1 - t) * pi / 2),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// شارة ستريك: نار ×N لما اللاعب يجاوب صح 3 مرات ورا بعض أو أكتر.
class StreakFlame extends StatelessWidget {
  const StreakFlame({super.key, required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    if (streak < 3) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF8A5A2B).withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '🔥×$streak',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}
