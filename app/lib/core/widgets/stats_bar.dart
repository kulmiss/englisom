import 'package:material_ui/material_ui.dart';

import '../l10n/so.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'motion.dart';

/// Home top bar: streak, points, hearts.
class StatsBar extends StatelessWidget {
  const StatsBar({
    super.key,
    required this.streak,
    required this.points,
    required this.hearts,
    this.unlimitedHearts = false,
  });

  final int streak;
  final int points;
  final int hearts;
  final bool unlimitedHearts;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: StatChip(
              icon: Icons.local_fire_department_rounded,
              iconColor: c.gold,
              value: '$streak',
              valueColor: c.goldText,
              label: 'Maalmo xiriir ah',
            ),
          ),
          Flexible(
            child: StatChip(
              icon: Icons.star_rounded,
              iconColor: c.primary,
              value: '$points',
              valueColor: c.primary,
              label: 'Dhibco',
            ),
          ),
          Flexible(
            child: StatChip(
              icon: Icons.favorite_rounded,
              iconColor: c.red,
              value: unlimitedHearts ? '∞' : '$hearts',
              valueColor: c.red,
              label: So.hearts,
            ),
          ),
        ],
      ),
    );
  }
}

class StatChip extends StatelessWidget {
  const StatChip({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.valueColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final Color valueColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PopOnChange(
            value: value,
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 6),
          // A big number or big text on a small phone: it gets smaller.
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: AppText.stat.copyWith(color: valueColor),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
