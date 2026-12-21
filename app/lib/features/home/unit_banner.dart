import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models.dart';

/// Primary card with the unit name and a guide (book) button.
class UnitBanner extends StatelessWidget {
  const UnitBanner({super.key, required this.unit, required this.onGuide});

  final Unit unit;
  final VoidCallback? onGuide;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: c.primaryDeep,
        borderRadius: BorderRadius.circular(22),
      ),
      padding: const EdgeInsets.only(bottom: 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
        decoration: BoxDecoration(
          color: c.primary,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${So.level} · ${So.unit} ${unit.number}'.toUpperCase(),
                    style: AppText.label.copyWith(
                      color: c.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    unit.title,
                    style: AppText.heading.copyWith(color: c.onPrimary),
                  ),
                ],
              ),
            ),
            if (onGuide != null)
              Semantics(
                button: true,
                label: So.grammarTip,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onGuide,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: c.onPrimary.withValues(alpha: 0.4),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.menu_book_rounded,
                      color: c.onPrimary,
                      size: 26,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
