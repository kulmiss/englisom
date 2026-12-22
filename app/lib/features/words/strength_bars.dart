import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// 3 small bars: red = weak, gold = OK, green = strong.
class StrengthBars extends StatelessWidget {
  StrengthBars({super.key, required int strength}) : bars = barsFor(strength);
  const StrengthBars.filled(this.bars, {super.key});

  /// How many bars are filled, 1 to 3.
  final int bars;

  static int barsFor(int strength) =>
      strength <= 2 ? 1 : (strength <= 5 ? 2 : 3);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = bars == 1 ? c.red : (bars == 2 ? c.gold : c.success);
    return Semantics(
      label: '$bars / 3',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 22,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                color: i < bars ? color : c.track,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
