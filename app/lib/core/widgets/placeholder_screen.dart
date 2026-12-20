import 'package:material_ui/material_ui.dart';

import '../l10n/so.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'geelo.dart';

/// Temporary screen for tabs that are not built yet.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Geelo(size: 140),
            const SizedBox(height: 16),
            Text(title, style: AppText.title.copyWith(color: c.ink)),
            const SizedBox(height: 4),
            Text(So.comingSoon, style: AppText.body.copyWith(color: c.muted)),
          ],
        ),
      ),
    );
  }
}
