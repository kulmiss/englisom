import 'package:drift/native.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/local/app_database.dart';
import 'package:englisom/data/local/database_provider.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/data/remote/api_client.dart';
import 'package:englisom/data/settings.dart';
import 'package:englisom/data/sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fake_api.dart';

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('content (course + unit packs)', () {
    test('downloads once, then opens offline from the phone', () async {
      final api = FakeApi();
      final repo = ApiContentRepository(api, db);
      final level = await repo.getLevel('A1');
      expect(level.units.single.title, 'Salaanta');
      expect(level.units.single.grammarTip, 'Talo');
      final lesson = level.units.single.lessons.single;
      expect(lesson.isDownloaded, isTrue);
      expect(lesson.questionCount, 3);
      expect(lesson.items.single.pronunciation, 'He-loo');
      expect(lesson.items.single.example, 'Hello, Amina!');

      api.online = false;
      final again = await repo.getLevel('A1');
      expect(again.units.single.lessons.single.items.single.english, 'Hello');
    });

    test('only changed units are downloaded again', () async {
      final api = FakeApi();
      var updated = 0;
      final repo = ApiContentRepository(api, db, onUpdated: () => updated++);
      await repo.getLevel('A1');
      api.calls.clear();

      await repo.getLevel('A1');
      await pumpEventQueue();
      expect(api.calls, ['GET /course']);
      expect(updated, 0);

      api.packVersion = 'v2';
      await repo.getLevel('A1');
      await pumpEventQueue();
      expect(api.calls.where((c) => c == 'GET /units/7/pack').length, 1);
      expect(updated, 1);
    });
  });

  group('sync', () {
    ProviderContainer make(FakeApi api) {
      final c = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          apiClientProvider.overrideWithValue(api),
        ],
      );
      addTearDown(c.dispose);
      c.read(authTokenProvider.notifier).set('token');
      return c;
    }

    test('a finished lesson waits on the phone and is sent later', () async {
      final api = FakeApi()..online = false;
      final c = make(api);
      await c
          .read(syncProvider.notifier)
          .recordAttempt(
            kind: 'lesson',
            lessonId: 70,
            answers: [
              {'item_id': 1, 'correct': true},
            ],
          );
      expect(await c.read(syncProvider.notifier).sync(), isFalse);
      expect(await db.countEvents(), 1);

      api.online = true;
      expect(await c.read(syncProvider.notifier).sync(), isTrue);
      expect(await db.countEvents(), 0);
      final attempt = (api.bodies['/sync']!['attempts'] as List).single as Map;
      expect(attempt['kind'], 'lesson');
      expect(attempt['lesson_id'], 70);
      expect((attempt['client_id'] as String).length, 36);
    });

    test('one refused attempt does not block the others', () async {
      final api = FakeApi()..refuseLessonId = 99;
      final c = make(api);
      final sync = c.read(syncProvider.notifier);
      await sync.recordAttempt(kind: 'lesson', lessonId: 99, answers: []);
      await sync.recordAttempt(kind: 'lesson', lessonId: 70, answers: []);
      expect(await sync.sync(), isTrue);
      expect(await db.countEvents(), 0);
      final sent = (api.bodies['/sync']!['attempts'] as List).single as Map;
      expect(sent['lesson_id'], 70);
    });

    test('"too many requests" (429) keeps the lessons on the phone', () async {
      final api = FakeApi()..failStatus = 429;
      final c = make(api);
      final sync = c.read(syncProvider.notifier);
      await sync.recordAttempt(kind: 'lesson', lessonId: 70, answers: []);
      expect(await sync.sync(), isFalse);
      expect(await db.countEvents(), 1);
    });

    test(
      'an ended sign-in (401) keeps the lessons and asks to sign in',
      () async {
        final api = FakeApi()..failStatus = 401;
        final c = make(api);
        final sync = c.read(syncProvider.notifier);
        await sync.recordAttempt(kind: 'lesson', lessonId: 70, answers: []);
        expect(await sync.sync(), isFalse);
        expect(await db.countEvents(), 1);
        expect(c.read(authTokenProvider), isNull);
      },
    );

    test('a quit lesson is sent as abandoned', () async {
      final api = FakeApi();
      final c = make(api);
      c
          .read(progressProvider.notifier)
          .quitLesson(
            lessonId: 70,
            answers: [
              {'item_id': 1, 'correct': false},
            ],
          );
      await pumpEventQueue();
      await c.read(syncProvider.notifier).sync();
      final sent = (api.bodies['/sync']!['attempts'] as List).single as Map;
      expect(sent['abandoned'], isTrue);
      expect(sent['lesson_id'], 70);
    });

    test('stars are sent as PUT /items/{id}/favorite', () async {
      final api = FakeApi();
      final c = make(api);
      c.read(progressProvider.notifier).toggleStar(1);
      await pumpEventQueue();
      await c.read(syncProvider.notifier).sync();
      expect(api.calls, contains('PUT /items/1/favorite'));
      expect(api.bodies['/items/1/favorite'], {'favorite': true});
    });

    test('after a sync the server copy wins', () async {
      final api = FakeApi()..points = 999;
      final c = make(api);
      await c.read(syncProvider.notifier).sync();
      final p = c.read(progressProvider);
      expect(p.points, 999);
      expect(p.name, 'Server');
      expect(p.streak, 3);
      expect(p.completed[70], 0.8);
      expect(p.memory[1]!.strength, 2);
      expect(p.starredWords, {1});
      expect(p.todayPoints, 60);
    });
  });

  test('settings come from GET /config', () async {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        apiClientProvider.overrideWithValue(FakeApi()),
      ],
    );
    addTearDown(c.dispose);
    c.read(settingsProvider);
    await pumpEventQueue();
    expect(c.read(settingsProvider).streakFreezePrice, 150);
    expect(c.read(settingsProvider).maxHearts, 4);
  });

  test('client ids are unique UUIDs', () {
    final a = newClientId();
    expect(RegExp(r'^[0-9a-f-]{36}$').hasMatch(a), isTrue);
    expect(a, isNot(newClientId()));
  });

  test('progress survives a restart (saved in the database)', () async {
    final c1 = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    c1.read(progressProvider.notifier).toggleStar(30);
    await pumpEventQueue();
    c1.dispose();

    final c2 = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(c2.dispose);
    c2.read(progressProvider);
    await pumpEventQueue();
    expect(c2.read(progressProvider).starredWords, contains(30));
  });

  test('progress JSON round trip', () {
    final back = UserProgress.fromJson(sampleProgress.toJson());
    expect(back.points, sampleProgress.points);
    expect(back.completed, sampleProgress.completed);
    expect(back.memory[2]!.strength, sampleProgress.memory[2]!.strength);
  });
}
