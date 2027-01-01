import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Fills the screen with [child] (a Column that may use Spacers). On a small
/// phone or with big text it scrolls instead of overflowing.
class FillOrScroll extends StatelessWidget {
  const FillOrScroll({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, box.maxHeight - padding.vertical),
        ),
        // Spacers keep working: they share what is left, or nothing.
        child: IntrinsicHeight(child: child),
      ),
    ),
  );
}
