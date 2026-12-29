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
