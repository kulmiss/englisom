import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/app_prefs.dart';
import '../../data/progress.dart';

/// Offers the placement test to a new learner who knows some English.
/// Hidden once they take it, turn it down, or finish a lesson.
class PlacementCard extends ConsumerWidget {
  const PlacementCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPrefsProvider);
    final fresh = ref.watch(
      progressProvider.select(
        (p) => p.completed.isEmpty && p.passedUnits.isEmpty,
      ),
    );
    if (prefs.placementDone || prefs.selfLevel == 0 || !fresh) {
      return const SizedBox.shrink();
    }
    final c = context.colors;
    // It lies over the map: with big text it must not cover the map.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Material(
          color: c.primarySoft,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: c.primary, width: 2),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => context.push('/placement'),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(
                children: [
                  Icon(Icons.rocket_launch_rounded, color: c.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          So.placementCardTitle,
                          style: AppText.label.copyWith(color: c.ink),
                        ),
                        Text(
                          So.placementCardBody,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.body.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: So.placementNotNow,
                    onPressed: () =>
                        ref.read(appPrefsProvider.notifier).setPlacementDone(),
                    icon: Icon(Icons.close_rounded, color: c.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
