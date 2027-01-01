import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/geelo_message.dart';
import '../../data/settings.dart';

/// Covers the app when the admin closed it for maintenance, or when this
/// version is older than the oldest one the server still supports.
/// The page under it stays as it was, so an open lesson is not lost.
class AppGate extends ConsumerWidget {
  const AppGate({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    // Only an answer the server gave now: offline lessons must keep working.
    final tooOld =
        s.fresh &&
        isOlderVersion(ref.watch(appVersionProvider), s.minAppVersion);
    final closed = s.fresh && s.maintenance;
    return Stack(
      children: [
        ExcludeSemantics(excluding: tooOld || closed, child: child),
        if (tooOld || closed)
          Positioned.fill(
            child: Material(
              color: context.colors.bg,
              child: SafeArea(
                child: Center(
                  child: tooOld
                      ? GeeloMessage(
                          title: So.updateTitle,
                          message: So.updateBody,
                          actionLabel: So.updateBtn,
                          onAction: () => launchUrl(
                            Uri.parse(playStoreUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                        )
                      : GeeloMessage(
                          title: So.maintenanceTitle,
                          message: So.maintenanceBody,
                          actionLabel: So.tryAgain,
                          onAction: () =>
                              ref.read(settingsProvider.notifier).refresh(),
                        ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
