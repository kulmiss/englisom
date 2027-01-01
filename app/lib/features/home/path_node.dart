import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/motion.dart';

enum NodeKind { done, current, locked, chest, chestOpen }

/// A round lesson button on the map, with a 6 px tactile edge. The current
/// lesson sends out a soft ring. A lesson that was just finished, or a chest
/// that just opened, pops with a burst of dots.
class PathNode extends ConsumerStatefulWidget {
  const PathNode({
    super.key,
    required this.kind,
    required this.onTap,
    required this.semanticLabel,
    this.size = 72,
  });

  final NodeKind kind;
  final VoidCallback onTap;
  final String semanticLabel;
  final double size;

  static const _edge = 6.0;
  static const _ring = 9.0;

  /// The full width and height, with the edge and the current lesson's ring.
  static double outerSize(NodeKind kind, double size) =>
      size + _edge + (kind == NodeKind.current ? _ring * 2 : 0);

  @override
  ConsumerState<PathNode> createState() => _PathNodeState();
}

class _PathNodeState extends ConsumerState<PathNode>
    with SingleTickerProviderStateMixin {
  bool _down = false;

  late final _change = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
    value: 1,
  )..addListener(_playChest);

  // Starts a little late, so the learner is back on the map to see it.
  late final _pop = CurvedAnimation(
    parent: _change,
    curve: const Interval(0.3, 1),
  );

  bool get _won =>
      widget.kind == NodeKind.done || widget.kind == NodeKind.chestOpen;

  static final _popScale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.25), weight: 30),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.25,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 70,
    ),
  ]);

  @override
  void didUpdateWidget(PathNode old) {
    super.didUpdateWidget(old);
    if (old.kind == widget.kind) return;
    _chestSound = widget.kind == NodeKind.chestOpen;
    reduceMotion(context) ? _playChest() : _change.forward(from: 0);
  }

  bool _chestSound = false;

  /// With the burst, not before it.
  void _playChest() {
    if (!_chestSound || _pop.value == 0) return;
    _chestSound = false;
    ref.read(audioProvider).effect(Sfx.chest);
  }

  void _tap() {
    ref.read(audioProvider).effect(Sfx.tap);
    widget.onTap();
  }

  @override
  void dispose() {
    _pop.dispose();
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final size = widget.size;
    const edgeH = PathNode._edge;
    final (
      Color face,
      Color edge,
      IconData icon,
      Color iconColor,
    ) = switch (widget.kind) {
      NodeKind.done => (c.gold, c.goldDeep, Icons.check_rounded, c.onGold),
      NodeKind.current => (
        c.primary,
        c.primaryDeep,
        Icons.star_outline_rounded,
        c.onPrimary,
      ),
      NodeKind.locked => (c.track, c.border, Icons.lock_rounded, c.muted),
      NodeKind.chest => (
        c.track,
        c.border,
        Icons.card_giftcard_rounded,
        c.muted,
      ),
      NodeKind.chestOpen => (
        c.gold,
        c.goldDeep,
        Icons.card_giftcard_rounded,
        c.onGold,
      ),
    };

    Widget node = SizedBox(
      width: size + edgeH,
      height: size + edgeH,
      child: Stack(
        children: [
          Positioned(
            top: edgeH,
            left: edgeH / 2,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: edge, shape: BoxShape.circle),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 60),
            top: _down ? edgeH : 0,
            left: edgeH / 2,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(color: face, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: size / 2),
            ),
          ),
        ],
      ),
    );

    if (widget.kind == NodeKind.current) {
      node = Container(
        padding: const EdgeInsets.all(PathNode._ring),
        decoration: BoxDecoration(shape: BoxShape.circle, color: c.surface),
        child: node,
      );
      node = Stack(
        children: [
          Positioned.fill(
            child: IdleLoop(
              rest: const Duration(milliseconds: 3200),
              builder: (animation, _) => RepaintBoundary(
                child: CustomPaint(painter: _RingPainter(animation, c.primary)),
              ),
            ),
          ),
          node,
        ],
      );
    }

    node = CustomPaint(
      painter: _won
          ? BurstPainter(_pop, colors: [c.gold, c.primary, c.success])
          : null,
      child: ScaleTransition(scale: _pop.drive(_popScale), child: node),
    );

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: _tap,
        child: node,
      ),
    );
  }
}

/// A ring that grows out of the current lesson and fades away.
class _RingPainter extends CustomPainter {
  _RingPainter(this.animation, this.color) : super(repaint: animation);
  final Animation<double> animation;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t == 0 || t == 1) return;
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 + 14 * Curves.easeOut.transform(t),
      Paint()..color = color.withValues(alpha: 0.35 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.animation != animation || old.color != color;
}
