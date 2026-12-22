import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/onboarding/sign_in_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/lesson/end_screens.dart';
import '../features/lesson/lesson_controller.dart';
import '../features/lesson/lesson_screen.dart';
import '../features/placement/placement_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/review/review_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/stories/stories_screen.dart';
import '../features/stories/story_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/shop/shop_screen.dart';
import '../features/words/words_screen.dart';

/// All app routes. Each tab keeps its own page stack.
GoRouter buildRouter({String initialLocation = '/splash'}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
    GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
    GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(shell: shell),
      branches: [
        _tab('/home', const HomeScreen()),
        _tab('/review', const ReviewScreen()),
        _tab('/words', const WordsScreen()),
        _tab('/shop', const ShopScreen()),
        _tab('/profile', const ProfileScreen()),
      ],
    ),
    GoRoute(
      path: '/lesson/:id',
      builder: (_, state) =>
          LessonScreen(lessonId: int.parse(state.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/lesson-done',
      redirect: (_, state) => state.extra is LessonSummary ? null : '/home',
      builder: (_, state) =>
          LessonDoneScreen(summary: state.extra! as LessonSummary),
    ),
    GoRoute(path: '/placement', builder: (_, _) => const PlacementScreen()),
    GoRoute(path: '/stories', builder: (_, _) => const StoriesScreen()),
    GoRoute(
      path: '/story/:id',
      builder: (_, state) =>
          StoryScreen(storyId: int.tryParse(state.pathParameters['id']!) ?? 0),
    ),
    GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
    GoRoute(path: '/daily-goal', builder: (_, _) => const DailyGoalScreen()),
    GoRoute(
      path: '/out-of-hearts',
      builder: (_, _) => const OutOfHeartsScreen(),
    ),
  ],
);

StatefulShellBranch _tab(String path, Widget screen) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => screen)],
);
