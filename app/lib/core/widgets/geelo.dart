import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum GeeloMood { happy, cheer, sad }

/// Geelo, the EngliSom camel. Drawn in code so it is tiny and sharp
/// at any size (no image files, fast on low-end phones).
///
/// He is alive: every few seconds he breathes and blinks, and he hops or
/// droops when his [mood] changes. Between those moves nothing is drawn, to
/// save battery. He stands still when the phone asks for less motion, or
/// when [animate] is false (small avatars).
class Geelo extends StatefulWidget {
  const Geelo({
    super.key,
    this.size = 120,
    this.mood = GeeloMood.happy,
    this.animate = true,
  });

  final double size;
  final GeeloMood mood;
  final bool animate;

  @override
  State<Geelo> createState() => _GeeloState();
}

class _GeeloState extends State<Geelo> with TickerProviderStateMixin {
  /// One breath with a blink.
  late final _idle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..addStatusListener(_onIdleStatus);

  /// The hop or droop after a mood change. 1 = finished.
  late final _react = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  Timer? _rest;
  int _breaths = 0;
  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateMoving();
  }

  @override
  void didUpdateWidget(Geelo old) {
    super.didUpdateWidget(old);
    _updateMoving();
    if (_moving && old.mood != widget.mood) _react.forward(from: 0);
  }

  void _updateMoving() {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final moving = widget.animate && !reduce;
    if (moving == _moving) return;
    _moving = moving;
    if (moving) {
      _restThenBreathe();
    } else {
      _rest?.cancel();
      _idle.value = 0;
      _react.value = 1;
    }
  }

  void _restThenBreathe() {
    _rest?.cancel();
    // Not always the same pause, so he does not look like a machine.
    _rest = Timer(Duration(milliseconds: 2200 + (_breaths % 3) * 800), () {
      _breaths++;
      _idle.forward(from: 0);
    });
  }

  void _onIdleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _moving) _restThenBreathe();
  }

  @override
  void dispose() {
    _rest?.cancel();
    _idle.dispose();
    _react.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Geelo',
      image: true,
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        // Only Geelo is drawn again when he moves, not the screen behind.
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _GeeloPainter(widget.mood, _idle, _react),
          ),
        ),
      ),
    );
  }
}

class _GeeloPainter extends CustomPainter {
  _GeeloPainter(this.mood, this.idle, this.react)
    : super(repaint: Listenable.merge([idle, react]));

  final GeeloMood mood;
  final Animation<double> idle;
  final Animation<double> react;

  /// 0 to 1 to 0 while [t] goes from [from] to [to], and 0 outside.
  static double _bump(double t, double from, double to) =>
      t <= from || t >= to ? 0 : math.sin((t - from) / (to - from) * math.pi);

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

    // The pose. All of these are 0 when he stands still.
    final breath = _bump(idle.value, 0, 1);
    final blink = _bump(idle.value, 0.4, 0.52);
    final earFlick = _bump(idle.value, 0.62, 0.8);
    final r = react.value;
    final cheer = mood == GeeloMood.cheer;
    // Right answer: two hops, the second one smaller.
    final hop = cheer
        ? _bump(r, 0.08, 0.55) * 11 + _bump(r, 0.6, 0.95) * 5
        : 0.0;
    // Wrong answer: the head sinks and stays low.
    final droop = mood == GeeloMood.sad ? Curves.easeOutBack.transform(r) : 0.0;

    // Shadow: smaller while he is in the air.
    p.color = _shadow;
    final air = 1 - hop * 0.035;
    canvas.drawOval(
      Rect.fromCenter(
        center: const Offset(42, 91.5),
        width: 56 * air,
        height: 7 * air,
      ),
      p,
    );
    canvas.translate(0, -hop);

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
    canvas.drawOval(
      Rect.fromLTRB(10, 44 - breath * 1.4, 72, 80 + breath * 0.6),
      p,
    );
    canvas.drawCircle(Offset(36, 46 - breath * 1.6), 15 + breath * 0.5, p);

    // Neck and head move together, around the bottom of the neck.
    canvas.translate(64, 58 - breath * 1.6);
    canvas.rotate(droop * 0.16 - hop * 0.008);
    canvas.translate(-64, -58);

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
    canvas.rotate(-0.25 - earFlick * 0.45 - droop * 0.5);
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
    if (cheer) {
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
      canvas.drawOval(
        Rect.fromCenter(
          center: const Offset(74, 22),
          width: 6.4,
          height: 6.4 * (1 - blink * 0.85),
        ),
        p,
      );
      if (blink < 0.5) {
        p.color = Colors.white;
        canvas.drawCircle(const Offset(75, 21), 1.1, p);
      }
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
  bool shouldRepaint(_GeeloPainter old) =>
      old.mood != mood || old.idle != idle || old.react != react;
}
