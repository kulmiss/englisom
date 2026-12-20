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

/// A pretend backend with the same answers as the Laravel API.
class FakeApi extends ApiClient {
  FakeApi() : super('http://test');

  bool online = true;
  String packVersion = 'v1';
  final calls = <String>[];
  final bodies = <String, Map<String, dynamic>?>{};
  int points = 0;

  void _check(String what) {
    calls.add(what);
    if (!online) throw Exception('offline');
  }

  @override
  Future<Map<String, dynamic>> get(String path) async {
    _check('GET $path');
    return switch (path) {
      '/course' => {
        'levels': [
          {
            'id': 1,
            'code': 'A1',
            'title': 'Beginner',
            'title_so': 'Bilow',
            'units': [
              {
                'id': 7,
                'title': 'Greetings',
                'title_so': 'Salaanta',
                'pack_version': packVersion,
                'lessons': [
                  {'id': 70, 'title_so': 'Salaan', 'word_count': 1},
                ],
              },
            ],
          },
        ],
      },
      '/units/7/pack' => {
        'id': 7,
        'title_so': 'Salaanta',
        'grammar_tip_so': 'Talo',
        'pack_version': packVersion,
        'lessons': [
          {
            'id': 70,
            'title_so': 'Salaan',
            'question_count': 3,
            'items': [
              {
                'id': 1,
                'type': 'word',
                'english': 'Hello',
                'somali': 'Haye',
                'pronunciation_so': 'He-loo',
                'example_en': 'Hello, Amina!',
                'example_so': 'Haye, Amina!',
              },
            ],
          },
        ],
      },
      '/me' => {
        'user': {'name': 'Server', 'points': points, 'streak_days': 3},
      },
      '/progress' => {
        'lessons': [
          {'lesson_id': 70, 'status': 'completed', 'best_score': 80},
        ],
        'words': [
          {
            'item_id': 1,
            'box': 2,
            'due_at': '2030-01-01T00:00:00Z',
            'is_favorite': true,
          },
        ],
      },
      '/stats/weekly' => {
        'days': [
          for (var i = 0; i < 7; i++) {'points': i * 10},
        ],
      },
      '/config' => {
        'hearts_max': 4,
        'shop': [
          {'key': 'streak_freeze', 'price_points': 150},
          {'key': 'hearts_refill', 'price_points': 300},
        ],
      },
      _ => throw Exception('unknown $path'),
    };
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    _check('POST $path');
    bodies[path] = body;
    points += 50;
    return {
      'results': [],
      'user': {'points': points},
    };
  }

  @override
  Future<Map<String, dynamic>> send(
    String method,
    String path,
    Map<String, dynamic>? body,
  ) async {
    _check('$method $path');
    bodies[path] = body;
    return {};
  }
}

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
