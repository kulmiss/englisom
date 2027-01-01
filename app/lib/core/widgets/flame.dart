import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// The streak flame. It flickers, rests a moment, and flickers again.
class Flame extends StatelessWidget {
  const Flame({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IdleLoop(
      duration: const Duration(milliseconds: 1800),
      rest: const Duration(milliseconds: 500),
      builder: (animation, _) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(size),
          painter: _FlamePainter(animation),
        ),
      ),
    ),
  );
}

class _FlamePainter extends CustomPainter {
  _FlamePainter(this.animation) : super(repaint: animation);
  final Animation<double> animation;

  @override
  void paint(Canvas canvas, Size size) {
    // Draw on a 100 x 100 grid, then scale.
    canvas.scale(size.width / 100, size.height / 100);
    final t = animation.value;
    // The movement grows and dies out, so the flame never jumps.
    final strength = math.sin(t * math.pi);
    double wave(double times, double phase) =>
        (math.sin(t * math.pi * 2 * times + phase) - math.sin(phase)) *
        strength;

    final paint = Paint();
    _flame(canvas, paint..color = const Color(0xFFFF8A1F), 1, wave(3, 0));
    _flame(canvas, paint..color = const Color(0xFFFFB82E), 0.68, wave(3, 1.2));
    _flame(canvas, paint..color = const Color(0xFFFFF0B8), 0.36, wave(4, 2.1));
  }

  /// One flame shape standing on the ground. [bend] moves its tip.
  void _flame(Canvas canvas, Paint paint, double scale, double bend) {
    final w = 34 * scale;
    final h = 86 * scale + bend * 3;
    final tip = Offset(50 + bend * 7, 94 - h);
    canvas.drawPath(
      Path()
        ..moveTo(50, 94)
        ..cubicTo(
          50 - w * 0.8,
          94,
          50 - w,
          94 - h * 0.18,
          50 - w,
          94 - h * 0.34,
        )
        ..cubicTo(
          50 - w,
          94 - h * 0.56,
          50 - w * 0.4 + bend * 3,
          94 - h * 0.66,
          tip.dx,
          tip.dy,
        )
        ..cubicTo(
          50 + w * 0.3 + bend * 3,
          94 - h * 0.78,
          50 + w,
          94 - h * 0.6,
          50 + w,
          94 - h * 0.34,
        )
        ..cubicTo(50 + w, 94 - h * 0.18, 50 + w * 0.8, 94, 50, 94)
        ..close(),
      paint,
    );
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.animation != animation;
}
