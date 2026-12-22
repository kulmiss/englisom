import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

enum NodeKind { done, current, locked, chest, chestOpen }

/// A round lesson button on the map, with a 6 px tactile edge.
class PathNode extends StatefulWidget {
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
  State<PathNode> createState() => _PathNodeState();
}

class _PathNodeState extends State<PathNode> {
  bool _down = false;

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
    }

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: node,
      ),
    );
  }
}
