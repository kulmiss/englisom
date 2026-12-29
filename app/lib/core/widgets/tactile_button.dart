import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../audio.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';

enum TactileStyle { primary, success, red, gold, secondary }

/// The main button: full width, 56 high, radius 18, with a 4 px "deep" edge.
/// When pressed it moves down 4 px and the edge disappears.
class TactileButton extends ConsumerStatefulWidget {
  const TactileButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.style = TactileStyle.primary,
    this.icon,
    this.tapSound = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final TactileStyle style;
  final IconData? icon;

  /// False when pressing it makes another sound, like right or wrong.
  final bool tapSound;

  @override
  ConsumerState<TactileButton> createState() => _TactileButtonState();
}

class _TactileButtonState extends ConsumerState<TactileButton> {
  bool _down = false;

  void _tap() {
    if (widget.tapSound) ref.read(audioProvider).effect(Sfx.tap);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = widget.onPressed != null;
    final (Color face, Color edge, Color text, Color? line) = switch (enabled
        ? widget.style
        : null) {
      null => (c.track, c.border, c.muted, null),
      TactileStyle.primary => (c.primary, c.primaryDeep, c.onPrimary, null),
      TactileStyle.success => (c.success, c.successDeep, c.onPrimary, null),
      TactileStyle.red => (c.red, c.redDeep, c.onPrimary, null),
      TactileStyle.gold => (c.gold, c.goldDeep, c.onGold, null),
      TactileStyle.secondary => (c.surface, c.border, c.ink, c.border),
    };
    const edgeH = 4.0;
    final pressed = _down && enabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: enabled ? _tap : null,
        child: SizedBox(
          height: 56 + edgeH,
          child: Stack(
            children: [
              Positioned.fill(
                top: edgeH,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: edge,
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 60),
                left: 0,
                right: 0,
                top: pressed ? edgeH : 0,
                height: 56,
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: face,
                    borderRadius: BorderRadius.circular(18),
                    border: line == null ? null : Border.all(color: line),
                  ),
                  // Long words or big phone text get smaller, never cut.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, color: text, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          widget.label.toUpperCase(),
                          style: AppText.button.copyWith(color: text),
                        ),
                      ],
                    ),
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
