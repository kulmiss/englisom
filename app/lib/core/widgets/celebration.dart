import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'geelo.dart';

/// Celebration effects, drawn in code (no image or Lottie files), so they
/// stay small and smooth on low-end phones. Each one plays once and then
/// stops, and they are skipped when the phone asks for less motion.

bool _reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// A burst of confetti that falls once over its child.
class Confetti extends StatefulWidget {
  const Confetti({
    super.key,
    required this.child,
    this.pieces = 36,
    this.on = true,
  });

  final Widget child;

  /// Few pieces on purpose: cheap to draw on any phone.
  final int pieces;

  /// False: only the child, no confetti.
  final bool on;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  late final List<_Piece> _pieces;

  static const _colors = [
    Color(0xFF1B66D1), // primary
    Color(0xFFFF9F3D), // gold
    Color(0xFF1C9A55), // green
    Color(0xFF3B82D6), // blue
    Color(0xFFF25C6E), // pink
  ];

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    _pieces = [
      for (var i = 0; i < widget.pieces; i++)
        _Piece(
          x: rnd.nextDouble(),
          drift: (rnd.nextDouble() - 0.5) * 0.3,
          delay: rnd.nextDouble() * 0.25,
          speed: 0.8 + rnd.nextDouble() * 0.5,
          spin: (rnd.nextDouble() - 0.5) * 12,
          size: 6 + rnd.nextDouble() * 6,
          color: _colors[i % _colors.length],
          round: rnd.nextBool(),
        ),
    ];
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ctrl.isAnimating && _ctrl.value == 0 && !_reduceMotion(context)) {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.on)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _ConfettiPainter(_ctrl, _pieces)),
              ),
            ),
          ),
      ],
    );
  }
}

class _Piece {
  const _Piece({
    required this.x,
    required this.drift,
    required this.delay,
    required this.speed,
    required this.spin,
    required this.size,
    required this.color,
    required this.round,
  });

  final double x, drift, delay, speed, spin, size;
  final Color color;
  final bool round;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.anim, this.pieces) : super(repaint: anim);
  final Animation<double> anim;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    if (t == 0 || t == 1) return;
    final paint = Paint();
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local == 0) continue;
      final y = -20 + local * p.speed * (size.height * 0.9);
      final x = (p.x + p.drift * local) * size.width;
      // Fade out at the end.
      final alpha = local > 0.75 ? (1 - local) / 0.25 : 1.0;
      paint.color = p.color.withValues(alpha: alpha);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.spin * local);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size,
            height: p.size * 0.5,
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// Geelo pops in, hops twice, with stars twinkling around (as in the
/// lesson-complete design).
class CelebratingGeelo extends StatefulWidget {
  const CelebratingGeelo({
    super.key,
    this.size = 180,
    this.mood = GeeloMood.cheer,
  });

  final double size;
  final GeeloMood mood;

  @override
  State<CelebratingGeelo> createState() => _CelebratingGeeloState();
}

class _CelebratingGeeloState extends State<CelebratingGeelo>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reduceMotion(context)) {
      _ctrl.value = 1;
    } else if (_ctrl.value == 0 && !_ctrl.isAnimating) {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.4,
      height: s * 1.1,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          final t = _ctrl.value;
          // 0 to 0.35: pop in. 0.35 to 1: two small hops.
          final pop = Curves.elasticOut.transform((t / 0.35).clamp(0.0, 1.0));
          final hopT = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
          final hop = math.sin(hopT * math.pi * 2).abs() * (1 - hopT);
          return Stack(
            alignment: Alignment.center,
            children: [
              _star(
                s,
                t,
                const Offset(-0.5, -0.25),
                0.18,
                const Color(0xFFFF9F3D),
                0.2,
              ),
              _star(
                s,
                t,
                const Offset(0.45, -0.38),
                0.14,
                const Color(0xFF62AEFF),
                0.3,
              ),
              _star(
                s,
                t,
                const Offset(0.5, 0.12),
                0.1,
                const Color(0xFFFF9F3D),
                0.4,
              ),
              Transform.translate(
                offset: Offset(0, -hop * s * 0.12),
                child: Transform.scale(scale: 0.4 + 0.6 * pop, child: child),
              ),
            ],
          );
        },
        child: Geelo(size: s, mood: widget.mood),
      ),
    );
  }

  /// A star at [at] (fraction of size from the centre) that pops in after
  /// [start] and then gently pulses.
  Widget _star(
    double s,
    double t,
    Offset at,
    double scale,
    Color color,
    double start,
  ) {
    final v = ((t - start) / 0.3).clamp(0.0, 1.0);
    final pulse = 1 + 0.15 * math.sin(t * math.pi * 4);
    return Transform.translate(
      offset: Offset(at.dx * s, at.dy * s),
      child: Transform.scale(
        scale: Curves.easeOutBack.transform(v) * pulse,
        child: Icon(Icons.star_rounded, size: s * scale * 2, color: color),
      ),
    );
  }
}

/// A number that counts up from 0, e.g. points on the lesson-end screen.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, this.suffix = '', this.style});

  final int value;
  final String suffix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return Text('$value$suffix', style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => Text('${v.round()}$suffix', style: style),
    );
  }
}

/// Pops its child in with a little bounce (e.g. the tick after a right
/// answer).
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.order = 0});
  final Widget child;

  /// Things with a higher number come a little later: 0, 1, 2...
  final int order;

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return child;
    final wait = order * 120;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: order == 0 ? 0.3 : 0, end: 1),
      duration: Duration(milliseconds: 500 + wait),
      curve: Interval(wait / (500 + wait), 1, curve: Curves.elasticOut),
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: child,
    );
  }
}
