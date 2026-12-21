import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

enum NodeKind { done, current, locked, chest, chestOpen }

/// A round lesson node on the path: 72 wide with a 6 px tactile edge.
class PathNode extends StatefulWidget {
  const PathNode({
    super.key,
    required this.kind,
    required this.onTap,
    required this.semanticLabel,
    this.bubble,
  });

  final NodeKind kind;
  final VoidCallback onTap;
  final String semanticLabel;

  /// Text in the bubble above the current lesson ("BILOW").
  final String? bubble;

  @override
  State<PathNode> createState() => _PathNodeState();
}

class _PathNodeState extends State<PathNode> {
  bool _down = false;
  static const _size = 72.0;
  static const _edge = 6.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
      width: _size,
      height: _size + _edge,
      child: Stack(
        children: [
          Positioned(
            top: _edge,
            child: Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(color: edge, shape: BoxShape.circle),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 60),
            top: _down ? _edge : 0,
            child: Container(
              width: _size,
              height: _size,
              decoration: BoxDecoration(color: face, shape: BoxShape.circle),
              child: Icon(icon, color: iconColor, size: 36),
            ),
          ),
        ],
      ),
    );

    if (widget.kind == NodeKind.current) {
      node = Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c.primarySoft, width: 8),
        ),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.bubble != null) _Bubble(text: widget.bubble!),
            node,
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border, width: 2),
      ),
      child: Text(
        text.toUpperCase(),
        style: AppText.stat.copyWith(color: c.primary),
      ),
    );
  }
}
