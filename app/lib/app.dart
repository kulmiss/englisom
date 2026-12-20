import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/so.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/app_prefs.dart';

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

class EngliSomApp extends ConsumerWidget {
  const EngliSomApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: So.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Follows the phone unless changed in Settings.
      themeMode: ref.watch(appPrefsProvider.select((p) => p.themeMode)),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
