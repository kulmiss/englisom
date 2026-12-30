import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'core/l10n/so.dart';
import 'core/reminders.dart';
import 'core/push.dart';
import 'core/router.dart';
import 'core/theme/app_theme.dart';
import 'data/app_prefs.dart';
import 'data/content_repository.dart';
import 'data/media_cache.dart';
import 'data/progress.dart';
import 'data/remote/api_client.dart';
import 'data/quests.dart';
import 'data/settings.dart';
import 'data/sync.dart';
import 'features/gate/app_gate.dart';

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
    // While the app stays open: hearts come back and a new day starts
    // (today's points and quests start again at midnight) without closing the app.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (!mounted) return;
      ref.read(progressProvider.notifier)
        ..refillHearts()
        ..newDay();
      ref.read(questsProvider.notifier).refresh();
    });
  }

  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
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
    ref.read(progressProvider.notifier)
      ..refillHearts()
      ..newDay();
    ref.read(questsProvider.notifier).refresh();
    ref.read(syncProvider.notifier).sync();
    ref.read(settingsProvider.notifier).refresh();
    ref.read(pushRegistrationProvider).register();
    _saveMedia();
    _planReminders();
  }

  /// Saves the admin's pictures and recordings for offline lessons.
  void _saveMedia() {
    final cache = ref.read(mediaCacheProvider);
    final level = ref.read(levelProvider).value;
    if (cache == null || level == null) return;
    cache.fill(
      MediaCache.urlsOf(level),
      wifiOnly: ref.read(appPrefsProvider).wifiOnlyDownloads,
    );
  }

  /// Plans the next week of study reminders on the phone.
  void _planReminders() {
    final prefs = ref.read(appPrefsProvider);
    final day = ref.read(questsProvider.notifier).today;
    // Signed out (with a server): nobody to remind.
    final signedIn =
        ref.read(apiClientProvider) == null ||
        ref.read(authTokenProvider) != null;
    ref
        .read(remindersProvider)
        .plan(
          on: prefs.remindersOn && prefs.onboarded && signedIn,
          time: prefs.reminder,
          studiedToday:
              day.count(QuestKind.lessons) + day.count(QuestKind.review) > 0,
        );
  }

  @override
  Widget build(BuildContext context) {
    // Plan again when the time or switch changes, or after studying today
    // (then today's reminder is dropped).
    ref.listen(
      appPrefsProvider.select((p) => (p.reminder, p.remindersOn, p.onboarded)),
      (_, _) => _planReminders(),
    );
    ref.listen(authTokenProvider, (_, _) => _planReminders());
    if (ref.watch(mediaCacheProvider) != null) {
      ref.listen(levelProvider, (_, _) => _saveMedia());
    }
    ref.listen(
      questsProvider.select(
        (d) => d.count(QuestKind.lessons) + d.count(QuestKind.review) > 0,
      ),
      (_, _) => _planReminders(),
    );
    return MaterialApp.router(
      title: So.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      // Follows the phone unless changed in Settings.
      themeMode: ref.watch(appPrefsProvider.select((p) => p.themeMode)),
      routerConfig: ref.watch(routerProvider),
      builder: (_, child) => AppGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
