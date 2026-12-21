import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum GeeloMood { happy, cheer, sad }

/// Geelo, the EngliSom camel. Drawn in code so it is tiny and sharp
/// at any size (no image files, fast on low-end phones).
/// A Lottie version can replace this later.
class Geelo extends StatelessWidget {
  const Geelo({super.key, this.size = 120, this.mood = GeeloMood.happy});

  final double size;
  final GeeloMood mood;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Geelo',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _GeeloPainter(mood)),
      ),
    );
  }
}

class _GeeloPainter extends CustomPainter {
  _GeeloPainter(this.mood);
  final GeeloMood mood;

  static const _body = Color(0xFFE8A35A);
  static const _dark = Color(0xFFCF7F3A);
  static const _snout = Color(0xFFF7CF98);
  static const _eye = Color(0xFF14142B);
  static const _scarf = Color(0xFF3B82D6);
  static const _cheek = Color(0xFFF4A0A0);
  static const _shadow = Color(0x2214142B);

  @override
  void paint(Canvas canvas, Size size) {
    // Draw on a 100 x 100 grid, then scale.
    canvas.scale(size.width / 100, size.height / 100);
    final p = Paint()..isAntiAlias = true;

    // Shadow
    p.color = _shadow;
    canvas.drawOval(const Rect.fromLTWH(14, 88, 56, 7), p);

    // Legs
    p.color = _dark;
    final legs = RRect.fromRectAndRadius(
      const Rect.fromLTWH(24, 66, 8, 25),
      const Radius.circular(3),
    );
    canvas.drawRRect(legs, p);
    canvas.drawRRect(legs.shift(const Offset(30, 0)), p);

    // Body + hump
    p.color = _body;
    canvas.drawOval(const Rect.fromLTWH(10, 44, 62, 36), p);
    canvas.drawCircle(const Offset(36, 46), 15, p);

    // Neck
    final neck = Path()
      ..moveTo(58, 60)
      ..quadraticBezierTo(62, 42, 66, 30)
      ..lineTo(76, 32)
      ..quadraticBezierTo(72, 48, 70, 62)
      ..close();
    canvas.drawPath(neck, p);

    // Ear
    p.color = _dark;
    canvas.save();
    canvas.translate(67, 15);
    canvas.rotate(-0.25);
    canvas.drawOval(const Rect.fromLTWH(-3, -6, 7, 12), p);
    canvas.restore();

    // Head
    p.color = _body;
    canvas.drawCircle(const Offset(75, 26), 13, p);
    // Snout
    p.color = _snout;
    canvas.drawOval(const Rect.fromLTWH(78, 24, 18, 14), p);
    // Nostril
    p.color = _eye;
    canvas.drawCircle(const Offset(91, 29), 1.1, p);

    // Eye
    if (mood == GeeloMood.cheer) {
      final eyeLine = Paint()
        ..color = _eye
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        const Rect.fromLTWH(70, 18, 8, 7),
        math.pi,
        math.pi,
        false,
        eyeLine,
      );
    } else {
      p.color = _eye;
      canvas.drawCircle(const Offset(74, 22), 3.2, p);
      p.color = Colors.white;
      canvas.drawCircle(const Offset(75, 21), 1.1, p);
    }
    if (mood == GeeloMood.sad) {
      final brow = Paint()
        ..color = _eye
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(70, 15), const Offset(77, 17), brow);
    }

    // Cheek
    p.color = _cheek.withValues(alpha: 0.8);
    canvas.drawOval(const Rect.fromLTWH(66, 26, 6, 3.5), p);

    // Mouth
    final mouth = Paint()
      ..color = _eye
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    switch (mood) {
      case GeeloMood.happy:
        canvas.drawArc(
          const Rect.fromLTWH(80, 28, 10, 6),
          0.2,
          2.6,
          false,
          mouth,
        );
      case GeeloMood.cheer:
        p.color = _eye;
        final open = Path()
          ..moveTo(80, 31)
          ..quadraticBezierTo(85, 39, 90, 31)
          ..close();
        canvas.drawPath(open, p);
      case GeeloMood.sad:
        canvas.drawArc(
          const Rect.fromLTWH(81, 32, 9, 5),
          math.pi + 0.3,
          math.pi - 0.6,
          false,
          mouth,
        );
    }

    // Scarf with star
    p.color = _scarf;
    final scarf = RRect.fromRectAndRadius(
      const Rect.fromLTWH(62, 41, 17, 6),
      const Radius.circular(3),
    );
    canvas.save();
    canvas.translate(70, 44);
    canvas.rotate(-0.2);
    canvas.translate(-70, -44);
    canvas.drawRRect(scarf, p);
    canvas.restore();
    p.color = Colors.white;
    _star(canvas, const Offset(70, 45), 2.2, p);
  }

  void _star(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final rad = i.isEven ? r : r * 0.45;
      final a = -math.pi / 2 + i * math.pi / 5;
      final pt = c + Offset(math.cos(a) * rad, math.sin(a) * rad);
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(path..close(), p);
  }

  @override
  bool shouldRepaint(_GeeloPainter old) => old.mood != mood;
}
