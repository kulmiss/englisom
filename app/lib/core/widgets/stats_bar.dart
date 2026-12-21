import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';

/// Home top bar: language chip, streak, points, hearts.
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: c.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text('EN', style: AppText.stat.copyWith(color: c.primary)),
          ),
          StatChip(
            icon: Icons.local_fire_department_rounded,
            iconColor: c.gold,
            value: '$streak',
            valueColor: c.goldText,
            label: 'Maalmo xiriir ah',
          ),
          StatChip(
            icon: Icons.star_rounded,
            iconColor: c.primary,
            value: '$points',
            valueColor: c.primary,
            label: 'Dhibco',
          ),
          StatChip(
            icon: Icons.favorite_rounded,
            iconColor: c.red,
            value: unlimitedHearts ? '∞' : '$hearts',
            valueColor: c.red,
            label: 'Wadnaha',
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
          Icon(icon, color: iconColor, size: 24),
          const SizedBox(width: 6),
          Text(value, style: AppText.stat.copyWith(color: valueColor)),
        ],
      ),
    );
  }
}
