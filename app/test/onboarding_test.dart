import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/app_prefs.dart';
import 'package:englisom/data/auth.dart';
import 'package:englisom/data/mistakes.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/data/quests.dart';
import 'package:englisom/data/remote/api_client.dart';
import 'package:englisom/data/sync.dart';
import 'package:englisom/features/stories/story_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_api.dart';

class AuthApi extends FakeApi {
  int userId = 7;
  bool isNew = true;

  @override
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (path == '/auth/google') {
      bodies[path] = body;
      return {
        'token': 'sanctum-token',
        'is_new': isNew,
        'user': {'id': userId, 'name': 'Amina', 'points': 5},
      };
    }
    return super.post(path, body);
  }
}

void main() {
  testWidgets('new learner: splash, welcome, 4 steps, then sign-in', (
    tester,
  ) async {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text(So.tagline), findsOneWidget);

    await tester.tap(find.text(So.getStarted.toUpperCase()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(So.reasons['work']!));
    await tester.pumpAndSettle();
    await tester.tap(find.text(So.continueBtn.toUpperCase()));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('15 ${So.minutesShort}'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(So.continueBtn.toUpperCase()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(So.continueBtn.toUpperCase())); // reminder
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel(So.levelsSelf.first));
    await tester.pumpAndSettle();
    await tester.tap(find.text(So.continueBtn.toUpperCase()));
    await tester.pumpAndSettle();

    expect(find.text(So.signInTitle), findsOneWidget);
    expect(c.read(appPrefsProvider).onboarded, isTrue);
    expect(c.read(appPrefsProvider).learningReason, 'work');
    expect(c.read(progressProvider).dailyGoal, 30);
  });

  group('auth', () {
    late ProviderContainer c;
    late AuthApi api;
    late MemoryTokenStore store;

    setUp(() {
      api = AuthApi();
      store = MemoryTokenStore();
      c = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          tokenStoreProvider.overrideWithValue(store),
          googleIdTokenProvider.overrideWithValue(() async => 'google-id'),
        ],
      );
    });
    tearDown(() => c.dispose());

    test(
      'Google sign-in saves the token and sends onboarding answers',
      () async {
        expect(await c.read(authProvider).signInWithGoogle(), isNull);
        expect(api.bodies['/auth/google']!['id_token'], 'google-id');
        expect(c.read(authTokenProvider), 'sanctum-token');
        expect(await store.read(), 'sanctum-token');
        expect(api.calls, contains('PATCH /me'));
        expect(api.bodies['/me']!['daily_goal'], isNotNull);
      },
    );

    test('cancelled Google sign-in changes nothing', () async {
      final c2 = ProviderContainer(
        overrides: [
          apiClientProvider.overrideWithValue(api),
          googleIdTokenProvider.overrideWithValue(() async => null),
        ],
      );
      addTearDown(c2.dispose);
      expect(
        await c2.read(authProvider).signInWithGoogle(),
        SignInError.cancelled,
      );
      expect(c2.read(authTokenProvider), isNull);
    });

    test('sign out removes the token and unsent events', () async {
      await c.read(authProvider).signInWithGoogle();
      api.online = false;
      await c.read(syncProvider.notifier).recordCall('PATCH', '/me', {});
      await c.read(authProvider).signOut();
      expect(c.read(authTokenProvider), isNull);
      expect(await store.read(), isNull);
      expect(c.read(syncProvider).pending, 0);
    });

    test('sign out forgets mistakes, stories and quests', () async {
      await c.read(authProvider).signInWithGoogle();
      c.read(mistakesProvider.notifier).record(1, false);
      c.read(storiesDoneProvider.notifier).markDone(1);
      c
          .read(questsProvider.notifier)
          .lessonFinished(
            isReview: false,
            perfect: true,
            correct: 5,
            newWords: 3,
          );
      await c.read(authProvider).signOut();
      expect(c.read(mistakesProvider), isEmpty);
      expect(c.read(storiesDoneProvider), isEmpty);
      expect(c.read(questsProvider).count(QuestKind.lessons), 0);
    });

    test(
      'a different learner does not get the last one\'s unsent lessons',
      () async {
        SharedPreferences.setMockInitialValues({'lastUserId': 99});
        final sp = await SharedPreferences.getInstance();
        final c2 = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(api),
            tokenStoreProvider.overrideWithValue(store),
            googleIdTokenProvider.overrideWithValue(() async => 'google-id'),
            sharedPrefsProvider.overrideWithValue(sp),
          ],
        );
        addTearDown(c2.dispose);
        await c2
            .read(syncProvider.notifier)
            .recordAttempt(kind: 'lesson', lessonId: 70, answers: []);
        await c2.read(authProvider).signInWithGoogle();
        expect(api.bodies['/sync'], isNull);
        expect(sp.getInt('lastUserId'), 7);
      },
    );

    test('an existing learner keeps their daily goal on a new phone', () async {
      api.isNew = false;
      c.read(progressProvider.notifier).setDailyGoal(50, send: false);
      await c.read(authProvider).signInWithGoogle();
      expect(api.calls, isNot(contains('PATCH /me')));
    });
  });
}
