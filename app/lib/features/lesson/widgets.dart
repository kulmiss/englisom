import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';

/// Answer tile with a tactile edge. Selected = primary soft + 2 px border.
class AnswerTile extends StatefulWidget {
  const AnswerTile({
    super.key,
    required this.child,
    required this.onTap,
    this.selected = false,
    this.state = TileState.normal,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final TileState state;
  final EdgeInsets padding;

  @override
  State<AnswerTile> createState() => _AnswerTileState();
}

enum TileState { normal, correct, wrong, disabled }

class _AnswerTileState extends State<AnswerTile> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (
      Color bg,
      Color border,
      Color edge,
      double width,
    ) = switch (widget.state) {
      TileState.correct => (c.successSoft, c.success, c.success, 2.0),
      TileState.wrong => (c.redSoft, c.red, c.red, 2.0),
      TileState.disabled => (c.bg, c.border, c.border, 1.0),
      TileState.normal when widget.selected => (
        c.primarySoft,
        c.primary,
        c.primary,
        2.0,
      ),
      TileState.normal => (c.surface, c.border, c.border, 1.0),
    };
    const edgeH = 4.0;
    final pressed = _down && widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null
          ? null
          : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        margin: EdgeInsets.only(top: pressed ? edgeH : 0),
        padding: EdgeInsets.only(bottom: pressed ? 0 : edgeH),
        decoration: BoxDecoration(
          color: edge,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: width),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Speaker button with the word ("Dhageyso").
class SpeakerChip extends StatelessWidget {
  const SpeakerChip({
    super.key,
    required this.text,
    required this.onTap,
    this.big = false,
  });

  final String text;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
            boxShadow: [c.shadow],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.volume_up_rounded, color: c.primary, size: 26),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  text,
                  style: (big ? AppText.title : AppText.heading).copyWith(
                    color: c.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A word picture on a soft tile. Shows an empty tile when the asset
/// cannot be read (it never crashes a lesson).
class WordPicture extends StatelessWidget {
  const WordPicture({
    super.key,
    required this.asset,
    this.height = 90,
    this.tint,
  });
  final String asset;
  final double height;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Decode at the size shown, so low-end phones use little memory.
    final px = (height * MediaQuery.devicePixelRatioOf(context)).round();
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: tint ?? c.track,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: EdgeInsets.all(height * 0.06),
      alignment: Alignment.center,
      child: Image.asset(
        asset,
        cacheHeight: px.clamp(48, 320),
        fit: BoxFit.contain,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}
