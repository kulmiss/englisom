import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:englisom/app.dart';
import 'package:englisom/core/app_info.dart';
import 'package:englisom/core/audio.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/push.dart';
import 'package:englisom/core/router.dart';
import 'package:englisom/data/auth.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/media_cache.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/data/remote/api_client.dart';
import 'package:englisom/data/settings.dart';
import 'package:englisom/data/sync.dart';
import 'package:englisom/features/gate/app_gate.dart';
import 'package:englisom/features/lesson/end_screens.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/exercises.dart';
import 'package:englisom/features/placement/placement.dart';
import 'package:englisom/features/shop/shop_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:englisom/core/theme/app_colors.dart';
import 'package:englisom/core/theme/app_theme.dart';

import 'fake_api.dart';

class _FakePush implements Push {
  bool forgotten = false;
  @override
  Future<String?> token() async => 'push-token';
  @override
  Stream<String> get newTokens => const Stream.empty();
  @override
  Future<void> forget() async => forgotten = true;
}

void main() {
  ProviderContainer make(
    FakeApi api, {
    Push push = const NoPush(),
    String? zone,
  }) {
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        pushProvider.overrideWithValue(push),
        phoneTimezoneProvider.overrideWithValue(() async => zone),
        appVersionProvider.overrideWithValue('1.0.0'),
      ],
    );
    addTearDown(c.dispose);
    c.read(authTokenProvider.notifier).set('token');
    return c;
  }

  Future<void> finish(ProviderContainer c, int points) async {
    c
        .read(progressProvider.notifier)
        .finishLesson(
          lessonId: 70,
          accuracy: 1,
          points: points,
          wordIds: const [1],
          answers: const [
            {'item_id': 1, 'correct': true},
          ],
        );
    await pumpEventQueue();
  }

  group('saved results', () {
    test('a wrong address or a firewall never deletes them', () async {
      final api = FakeApi()
        ..failStatus = 404
        ..ours = false;
      final c = make(api);
      final sync = c.read(syncProvider.notifier);
      await sync.recordAttempt(kind: 'lesson', lessonId: 70, answers: []);
      expect(await sync.sync(), isFalse);
      expect(c.read(syncProvider).pending, 1);

      // The same answer from our own server: it will never take this one.
      api.ours = true;
      api.failStatus = null;
      expect(await sync.sync(), isTrue);
    });

    test('a lesson finished during a sync stays on the screen', () async {
      final api = FakeApi();
      final c = make(api);
      var first = true;
      api.duringMe = () async {
        if (!first) return;
        first = false;
        await finish(c, 13);
        // The old answer must not hide the lesson that was just finished.
        expect(c.read(progressProvider).points, 13);
      };
      expect(await c.read(syncProvider.notifier).sync(), isTrue);
      // It was sent in the next round, and that answer is shown.
      expect(api.bodies['/sync'], isNotNull);
      expect(c.read(syncProvider).pending, 0);
      expect(c.read(progressProvider).points, api.points);
    });
  });

  group('shop', () {
    test('two quick taps buy once', () async {
      final api = FakeApi()..points = 500;
      final c = make(api);
      await c.read(syncProvider.notifier).sync();
      final n = c.read(progressProvider.notifier);
      final both = await Future.wait([
        n.buyStreakFreeze(),
        n.buyStreakFreeze(),
      ]);
      expect(both, [null, null]);
      expect(api.shopCalls.length, 1);
    });

    test('a lost answer is asked again with the same purchase id', () async {
      final api = FakeApi()
        ..points = 500
        ..loseNextShopAnswer = true;
      final c = make(api);
      await c.read(syncProvider.notifier).sync();
      final n = c.read(progressProvider.notifier);
      expect(await n.buyStreakFreeze(), isNotNull);
      expect(await n.buyStreakFreeze(), isNull);
      expect(await n.buyStreakFreeze(), isNull);
      final ids = [for (final b in api.shopCalls) b!['purchase_id']];
      expect(ids[0], ids[1]);
      expect(ids[2], isNot(ids[1]));
    });
  });

  test('a name the server refuses is not saved', () {
    final c = make(FakeApi());
    final before = c.read(progressProvider).name;
    c.read(progressProvider.notifier).setName(' A ');
    expect(c.read(progressProvider).name, before);
    expect(c.read(syncProvider).pending, 0);
  });

  group('two English words with one Somali meaning', () {
    WordItem w(int id, String en, String so) =>
        WordItem(id: id, english: en, somali: so);
    final long = w(1, 'long', 'dheer');
    final tall = w(2, 'tall', 'dheer');
    final words = [
      long,
      tall,
      w(3, 'short', 'gaaban'),
      w(4, 'big', 'weyn'),
      w(5, 'small', 'yar'),
      w(6, 'new', 'cusub'),
    ];
    final lesson = Lesson(id: 1, unitId: 1, title: 'x', items: words);

    test('never offers two right answers, and typing takes both', () {
      for (var seed = 0; seed < 60; seed++) {
        for (final e in buildExercises(lesson, random: Random(seed))) {
          final pair = {long.id, tall.id};
          if (e is ChoiceExercise && pair.contains(e.item.id)) {
            final both = e.toSomali ? {'dheer'} : {'long', 'tall'};
            expect(e.options.where(both.contains).length, 1);
          }
          if (e is TypingExercise && pair.contains(e.item.id)) {
            expect(e.matches('long') && e.matches('tall'), isTrue);
            expect(e.matches('big'), isFalse);
          }
          if (e is MatchingExercise) {
            final somali = [for (final p in e.pairs) p.somali];
            expect(somali.toSet().length, somali.length);
          }
        }
      }
    });

    test('also in the placement test', () {
      final unit = Unit(id: 1, number: 1, title: 'x', lessons: [lesson]);
      for (var seed = 0; seed < 60; seed++) {
        final t = PlacementTest([unit], random: Random(seed));
        for (var q = t.current; q != null; q = t.current) {
          final both = q.toSomali ? {'dheer'} : {'long', 'tall'};
          if (both.contains(q.answer)) {
            expect(q.options.where(both.contains).length, 1);
          }
          t.answer(q.answer);
        }
      }
    });
  });

  test('points are counted like the server does', () {
    const r = PointsRules();
    expect(r.total(correct: 5, retry: false, review: false), 15);
    expect(r.total(correct: 5, retry: true, review: false), 7);
    expect(r.total(correct: 5, retry: false, review: true), 2);
    expect(r.total(correct: 5, retry: true, review: false, multiplier: 2), 14);
  });

  test('app texts can be changed in the admin panel', () async {
    addTearDown(() => So.custom = const {});
    final api = FakeApi()
      ..config = {
        'texts': {'ok': 'Haye', 'start': '  '},
      };
    final c = make(api);
    c.read(settingsProvider);
    await pumpEventQueue();
    expect(So.ok, 'Haye');
    expect(So.start, 'Bilow'); // An empty text keeps the normal one.
  });

  test('the server hears about a new time zone once', () async {
    final api = FakeApi();
    final c = make(api, zone: 'Europe/London');
    await c.read(syncProvider.notifier).sync();
    await c.read(syncProvider.notifier).sync();
    expect(api.calls.where((x) => x == 'PATCH /me').length, 1);
    expect(api.bodies['/me'], {'timezone': 'Europe/London'});
  });

  test('push address: sent once, and removed at sign-out', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final api = FakeApi();
    final push = _FakePush();
    final c = make(api, push: push);
    final reg = c.read(pushRegistrationProvider);
    await reg.register();
    await reg.register();
    expect(api.calls.where((x) => x == 'POST /devices').length, 1);
    expect(api.bodies['/devices'], {
      'fcm_token': 'push-token',
      'app_version': '1.0.0',
    });
    await c.read(authProvider).signOut();
    expect(api.bodies['/auth/logout'], {'fcm_token': 'push-token'});
    expect(push.forgotten, isTrue);
    expect(reg.sentToken, isNull);
  });

  test('push address: sent again after a new sign-in', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final api = _GoogleApi();
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        pushProvider.overrideWithValue(_FakePush()),
        phoneTimezoneProvider.overrideWithValue(() async => null),
        appVersionProvider.overrideWithValue('1.0.0'),
        googleIdTokenProvider.overrideWithValue(() async => 'google-id'),
      ],
    );
    addTearDown(c.dispose);
    c.read(authTokenProvider.notifier).set('old-token');
    await c.read(pushRegistrationProvider).register();
    // The old sign-in expired (no sign-out); someone signs in again.
    c.read(authTokenProvider.notifier).set(null);
    expect(await c.read(authProvider).signInWithGoogle(), isNull);
    await Future<void>.delayed(Duration.zero);
    expect(api.calls.where((x) => x == 'POST /devices').length, 2);
  });

  test('a new learner keeps the daily goal picked before sign-in', () async {
    final api = _GoogleApi(isNew: true);
    final c = ProviderContainer(
      overrides: [
        apiClientProvider.overrideWithValue(api),
        pushProvider.overrideWithValue(_FakePush()),
        phoneTimezoneProvider.overrideWithValue(() async => null),
        appVersionProvider.overrideWithValue('1.0.0'),
        googleIdTokenProvider.overrideWithValue(() async => 'google-id'),
      ],
    );
    addTearDown(c.dispose);
    // Onboarding: "20 minutes a day".
    c.read(progressProvider.notifier).setDailyGoal(40, send: false);
    expect(await c.read(authProvider).signInWithGoogle(), isNull);
    expect(api.bodies['/me']?['daily_goal'], 40);
    expect(c.read(progressProvider).dailyGoal, 40);
  });

  test('after midnight, today\'s points start from 0 (also offline)', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(progressProvider.notifier);
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    String key(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    n.state = UserProgress(
      dailyGoal: 30,
      todayPoints: 30,
      weekPoints: const [1, 2, 3, 4, 5, 6, 30],
      pointsDay: key(yesterday),
    );
    // Yesterday's goal was reached; today a lesson reaches it again.
    final reached = n.finishLesson(
      lessonId: 1,
      accuracy: 1,
      points: 30,
      wordIds: const [],
    );
    expect(reached, isTrue);
    final p = c.read(progressProvider);
    expect(p.todayPoints, 30);
    expect(p.weekPoints, [2, 3, 4, 5, 6, 30, 30]);
    expect(p.pointsDay, key(now));
  });

  test('offline, a lesson does not add a streak day on the phone', () async {
    final api = FakeApi()..online = false;
    final c = make(api);
    final n = c.read(progressProvider.notifier);
    n.state = const UserProgress(streak: 4);
    n.finishLesson(lessonId: 1, accuracy: 1, points: 12, wordIds: const []);
    await pumpEventQueue();
    expect(c.read(progressProvider).streak, 4);
  });

  test('offline after missed days, the lost streak shows 0', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(progressProvider.notifier);
    String key(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';
    final now = DateTime.now();
    final day = const Duration(days: 1);
    // Last counted 3 days ago, 1 freeze: 2 missed days end the streak.
    n.state = UserProgress(
      streak: 8,
      streakFreezes: 1,
      pointsDay: key(now.subtract(day)),
      lastStreakDay: key(now.subtract(day * 3)),
    );
    n.newDay(now);
    expect(c.read(progressProvider).streak, 0);
    // Last counted yesterday: the streak is still alive today.
    n.state = UserProgress(
      streak: 8,
      pointsDay: key(now.subtract(day)),
      lastStreakDay: key(now.subtract(day)),
    );
    n.newDay(now);
    expect(c.read(progressProvider).streak, 8);
  });

  test('practice gives back at most 5 hearts a day, like the server', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final n = c.read(progressProvider.notifier);
    void review() => n.finishLesson(
      lessonId: -1,
      accuracy: 1,
      points: 0,
      wordIds: const [1, 2, 3],
    );
    n.state = const UserProgress(hearts: 0);
    for (var i = 0; i < 3; i++) {
      review();
    }
    expect(c.read(progressProvider).hearts, 3);
    n.state = n.state.copyWith(hearts: 0);
    for (var i = 0; i < 3; i++) {
      review();
    }
    // Only 2 more: 5 hearts from practice today.
    expect(c.read(progressProvider).hearts, 2);
  });

  test('versions are compared as numbers', () {
    expect(isOlderVersion('1.2.0', '1.10.0'), isTrue);
    expect(isOlderVersion('1.10.0', '1.2.0'), isFalse);
    expect(isOlderVersion('1.0', '1.0.0'), isFalse);
    expect(isOlderVersion('', '9.0.0'), isFalse);
    expect(isOlderVersion('1.0.0', 'abc'), isFalse);
  });

  testWidgets('hearts come back while the app stays open', (t) async {
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/settings'),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.read(progressProvider.notifier).state = UserProgress(
      hearts: 0,
      nextHeartAt: DateTime.now().add(const Duration(seconds: 1)),
    );
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 1));
    expect(c.read(progressProvider).hearts, 0);
    // The test clock does not move the phone's clock: wait for real.
    await t.runAsync(() => Future<void>.delayed(const Duration(seconds: 1)));
    await t.pump(const Duration(minutes: 1));
    expect(c.read(progressProvider).hearts, 1);
  });

  testWidgets('a heart comes back while the out-of-hearts screen is open', (
    t,
  ) async {
    final c = make(FakeApi());
    c.read(progressProvider.notifier).state = UserProgress(
      hearts: 0,
      nextHeartAt: DateTime.now(),
    );
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const OutOfHeartsScreen(),
        ),
      ),
    );
    await t.pump();
    expect(c.read(progressProvider).hearts, 0);
    await t.pump(const Duration(seconds: 21));
    expect(c.read(progressProvider).hearts, 1);
  });

  test('double points stop when the event ends, also offline', () {
    final now = DateTime.now();
    AppSettings at(DateTime end) => AppSettings.fromJson({
      'points_multiplier': 2,
      'points_multiplier_ends_at': end.toUtc().toIso8601String(),
    });
    expect(at(now.add(const Duration(hours: 1))).pointsMultiplier, 2);
    expect(at(now.subtract(const Duration(minutes: 1))).pointsMultiplier, 1);
    // An older server sends no end: the multiplier stays as sent.
    expect(AppSettings.fromJson({'points_multiplier': 2}).pointsMultiplier, 2);
  });

  testWidgets("the example sentence plays the admin's recording", (t) async {
    final audio = _SpokenAudio();
    final word = WordItem.fromJson({
      'id': 1,
      'english': 'Water',
      'somali': 'Biyo',
      'example_en': 'I drink water.',
      'example_audio_url': 'https://example.test/water-example.mp3',
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [audioProvider.overrideWithValue(audio)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: IntroView(item: word, unitTitle: 'Food'),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    audio.said.clear();
    await t.tap(find.textContaining('I drink water.'));
    expect(audio.said, [
      ('I drink water.', 'https://example.test/water-example.mp3'),
    ]);
    expect(
      MediaCache.urlsOf(
        Level(
          id: 1,
          code: 'A1',
          title: 'A1',
          units: [
            Unit(
              id: 1,
              number: 1,
              title: 'Food',
              lessons: [
                Lesson(id: 1, unitId: 1, title: 'L', items: [word]),
              ],
            ),
          ],
        ),
      ),
      contains('https://example.test/water-example.mp3'),
    );
  });

  testWidgets('a lesson goes on when its unit leaves the map meanwhile', (
    t,
  ) async {
    var level = mockLevel;
    final lesson = mockLevel.units.first.lessons.first;
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/lesson/${lesson.id}'),
        ),
        levelProvider.overrideWith((ref) async => level),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 1));
    // The admin hides the unit; the map is loaded again during the lesson.
    level = mockLevel.withUnits(mockLevel.units.skip(1).toList());
    c.invalidate(levelProvider);
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
    expect(find.text(lesson.items.first.english), findsWidgets);
  });

  test('the small titles on the lesson-done cards are readable', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance();
      final y = b.computeLuminance();
      return (max(x, y) + 0.05) / (min(x, y) + 0.05);
    }

    for (final c in [AppColors.light, AppColors.dark]) {
      expect(contrast(c.successDeep, c.surface), greaterThanOrEqualTo(4.5));
      expect(
        contrast(c.primaryDeep, lessonDoneWhite),
        greaterThanOrEqualTo(4.5),
      );
      expect(contrast(c.gold, c.onGold), greaterThanOrEqualTo(4.5));
      expect(contrast(c.primary, c.onPrimary), greaterThanOrEqualTo(4.5));
    }
  });

  testWidgets('the shop hides an item the admin took off sale', (t) async {
    final api = FakeApi()
      ..config = {
        'shop': [
          {'key': 'streak_freeze', 'price_points': 150},
        ],
      };
    final c = make(api);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(body: ShopScreen()),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(So.streakFreeze), findsWidgets);
    expect(find.text(So.heartRefill), findsNothing);
  });

  group('closed app', () {
    Future<ProviderContainer> open(WidgetTester t, FakeApi api) async {
      final c = make(api);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AppGate(child: Text('lesson')),
          ),
        ),
      );
      await t.pumpAndSettle();
      return c;
    }

    testWidgets('maintenance covers the app until the server opens it', (
      t,
    ) async {
      final api = FakeApi()..config = {'maintenance_mode': true};
      await open(t, api);
      expect(find.text(So.maintenanceTitle), findsOneWidget);
      api.config = {};
      await t.tap(find.text(So.tryAgain.toUpperCase()));
      await t.pumpAndSettle();
      expect(find.text(So.maintenanceTitle), findsNothing);
    });

    testWidgets('an old version must update', (t) async {
      await open(t, FakeApi()..config = {'min_app_version': '1.0.1'});
      expect(find.text(So.updateTitle), findsOneWidget);
    });

    testWidgets('offline, the app opens again', (t) async {
      final api = FakeApi()..config = {'maintenance_mode': true};
      final c = await open(t, api);
      api.online = false;
      await c.read(settingsProvider.notifier).refresh();
      await t.pumpAndSettle();
      expect(find.text(So.maintenanceTitle), findsNothing);
    });
  });

  test('only uploaded files without a picture in the app are saved', () {
    const url = 'https://x.test/storage';
    const level = Level(
      id: 1,
      code: 'A1',
      title: 'x',
      units: [
        Unit(
          id: 1,
          number: 1,
          title: 'x',
          lessons: [
            Lesson(
              id: 1,
              unitId: 1,
              title: 'x',
              items: [
                WordItem(
                  id: 1,
                  english: 'apple',
                  somali: 'tufaax',
                  imageUrl: '$url/images/a.webp',
                  audioUrl: '$url/audio/a.mp3',
                ),
                WordItem(
                  id: 2,
                  english: 'zebra crossing',
                  somali: 'x',
                  imageUrl: '$url/images/z.webp',
                ),
              ],
            ),
          ],
        ),
      ],
    );
    expect(MediaCache.urlsOf(level), {
      '$url/audio/a.mp3',
      '$url/images/z.webp',
    });
    expect(MediaCache.nameFor('$url/audio/a.mp3'), endsWith('audio_a.mp3'));
  });

  test(
    'a saved file that is already gone does not stop new downloads',
    () async {
      final dir = await Directory.systemTemp.createTemp('media');
      addTearDown(() => dir.delete(recursive: true));
      final dio = Dio()..httpClientAdapter = _Bytes();
      const old = 'https://x.test/storage/audio/old.mp3';
      const fresh = 'https://x.test/storage/audio/new.mp3';
      final first = MediaCache(dir, dio: dio, onMobileData: () async => false);
      await first.open();
      await first.fill({old}, wifiOnly: false);
      expect(first.pathFor(old), isNotNull);
      // Removed by the phone (for example to free space) while the app ran.
      await File(first.pathFor(old)!).delete();
      await first.fill({fresh}, wifiOnly: false);
      expect(first.pathFor(fresh), isNotNull);
    },
  );

  test('a refused file does not block the files after it', () async {
    final dir = await Directory.systemTemp.createTemp('media');
    addTearDown(() => dir.delete(recursive: true));
    const bad = 'https://x.test/storage/audio/bad.mp3';
    const good = 'https://x.test/storage/audio/good.mp3';
    final cache = MediaCache(
      dir,
      dio: Dio()..httpClientAdapter = _RefuseOne(bad),
      onMobileData: () async => false,
    );
    await cache.open();
    await cache.fill({bad, good}, wifiOnly: false);
    expect(cache.pathFor(bad), isNull);
    expect(cache.pathFor(good), isNotNull);
  });

  test('half downloads from a closed app are removed', () async {
    final dir = await Directory.systemTemp.createTemp('media');
    addTearDown(() => dir.delete(recursive: true));
    final half = File('${dir.path}/x.mp3.part')..writeAsBytesSync([1]);
    await MediaCache(dir, onMobileData: () async => false).open();
    expect(half.existsSync(), isFalse);
  });
}

/// Refuses one address (as file storage does for a removed file).
class _RefuseOne extends _Bytes {
  _RefuseOne(this.refused);
  final String refused;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => options.uri.toString() == refused
      ? ResponseBody.fromString('no', 403)
      : super.fetch(options, requestStream, cancelFuture);
}

/// Answers every download with a few bytes.
class _Bytes implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromBytes([1, 2, 3], 200);

  @override
  void close({bool force = false}) {}
}

class _GoogleApi extends FakeApi {
  _GoogleApi({this.isNew = false});
  final bool isNew;

  @override
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (path == '/auth/google') {
      calls.add('POST $path');
      return {
        'token': 'new-token',
        'is_new': isNew,
        // A new account has the server's default goal.
        'user': {'id': 8, 'name': 'Hodan', 'daily_goal': 20},
      };
    }
    return super.post(path, body);
  }
}

class _SpokenAudio implements AudioService {
  final said = <(String, String?)>[];

  @override
  Future<void> speak(
    String text, {
    bool slow = false,
    String? url,
    String? slowUrl,
  }) async => said.add((text, url));

  @override
  void correct({bool combo = false}) {}

  @override
  void wrong() {}

  @override
  void effect(Sfx sound) {}
}
