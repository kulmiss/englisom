import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/so.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/app_prefs.dart';
import 'data/progress.dart';
import 'data/quests.dart';
import 'data/sync.dart';

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

class EngliSomApp extends ConsumerStatefulWidget {
  const EngliSomApp({super.key});

  @override
  ConsumerState<EngliSomApp> createState() => _EngliSomAppState();
}

class _EngliSomAppState extends ConsumerState<EngliSomApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _wake());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _wake();
  }

  /// On start and when the app comes back: refill hearts and sync.
  void _wake() {
    if (!mounted) return;
    ref.read(progressProvider.notifier).refillHearts();
    ref.read(questsProvider.notifier).refresh();
    ref.read(syncProvider.notifier).sync();
  }

  @override
  Widget build(BuildContext context) {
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
