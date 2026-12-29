import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Small movements that answer the learner. Like the celebration effects,
/// they are drawn in code, play once, and are skipped when the phone asks
/// for less motion.

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

enum NudgeKind {
  /// Grows a little and springs back: "yes!"
  bounce,

  /// Moves left and right: "no".
  shake,
}

/// Moves its child once each time [kind] changes to a new value.
/// Nothing plays when the widget first appears, or when [kind] is null.
class Nudge extends StatefulWidget {
  const Nudge({super.key, required this.kind, required this.child});

  final NudgeKind? kind;
  final Widget child;

  @override
  State<Nudge> createState() => _NudgeState();
}

class _NudgeState extends State<Nudge> with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  @override
  void didUpdateWidget(Nudge old) {
    super.didUpdateWidget(old);
    if (widget.kind != null &&
        widget.kind != old.kind &&
        !reduceMotion(context)) {
      _ctrl.forward(from: 0);
    }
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
      builder: (_, child) {
        final t = _ctrl.value;
        final fade = 1 - t;
        final bounce = widget.kind == NudgeKind.bounce;
        final shake = widget.kind == NudgeKind.shake;
        return Transform.translate(
          offset: Offset(shake ? math.sin(t * math.pi * 6) * 9 * fade : 0, 0),
          child: Transform.scale(
            scale: bounce ? 1 + math.sin(t * math.pi * 3) * 0.06 * fade : 1,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Plays a short movement again and again, with a rest between, so the
/// phone is not busy all the time. It stops when the screen is hidden.
class IdleLoop extends StatefulWidget {
  const IdleLoop({
    super.key,
    required this.builder,
    this.duration = const Duration(milliseconds: 1200),
    this.rest = const Duration(milliseconds: 1600),
    this.child,
  });

  /// Called with an animation that goes from 0 to 1 (it stays at 0 when the
  /// phone asks for less motion).
  final Widget Function(Animation<double> animation, Widget? child) builder;
  final Duration duration;
  final Duration rest;
  final Widget? child;

  @override
  State<IdleLoop> createState() => _IdleLoopState();
}

class _IdleLoopState extends State<IdleLoop>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(vsync: this, duration: widget.duration)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _restThenPlay();
    });
  Timer? _timer;
  bool _on = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final on = !reduceMotion(context);
    if (on == _on) return;
    _on = on;
    if (on) {
      _restThenPlay();
    } else {
      _timer?.cancel();
      _ctrl.value = 0;
    }
  }

  void _restThenPlay() {
    _timer?.cancel();
    _timer = Timer(widget.rest, () => _ctrl.forward(from: 0));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_ctrl, widget.child);
}

/// Dots that fly out from the middle once, while [animation] goes 0 to 1.
/// Paint it behind the thing that was won.
class BurstPainter extends CustomPainter {
  BurstPainter(this.animation, {required this.colors})
    : super(repaint: animation);

  final Animation<double> animation;
  final List<Color> colors;

  static const _dots = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    final out = Curves.easeOutCubic.transform(t);
    final center = size.center(Offset.zero);
    final paint = Paint();
    for (var i = 0; i < _dots; i++) {
      final angle = i * 2 * math.pi / _dots + 0.2;
      final far = size.shortestSide * (0.4 + out * (i.isEven ? 0.6 : 0.42));
      paint.color = colors[i % colors.length];
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * far,
        (i.isEven ? 5.0 : 3.5) * (1 - t),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(BurstPainter old) => old.animation != animation;
}

/// Its child gets big for a moment each time [value] changes.
class PopOnChange extends StatefulWidget {
  const PopOnChange({super.key, required this.value, required this.child});
  final Object value;
  final Widget child;

  @override
  State<PopOnChange> createState() => _PopOnChangeState();
}

class _PopOnChangeState extends State<PopOnChange>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 1,
  );

  static final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.3), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 1.3, end: 1), weight: 65),
  ]).chain(CurveTween(curve: Curves.easeOut));

  @override
  void didUpdateWidget(PopOnChange old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !reduceMotion(context)) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _ctrl.drive(_scale), child: widget.child);
}

/// Builds with a number that grows from 0 to [value], and moves on when
/// [value] changes. For bars and charts.
class GrowTo extends StatelessWidget {
  const GrowTo({super.key, required this.value, required this.builder});
  final double value;
  final Widget Function(double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: reduceMotion(context)
        ? Duration.zero
        : const Duration(milliseconds: 700),
    curve: Curves.easeOutCubic,
    builder: (_, v, _) => builder(v),
  );
}
