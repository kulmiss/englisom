import 'package:drift/native.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/local/app_database.dart';
import 'package:englisom/data/local/database_provider.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/data/remote/api_client.dart';
import 'package:englisom/data/sync.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// A pretend server.
class FakeApi extends ApiClient {
  FakeApi() : super('http://test');

  bool online = true;
  int contentVersion = 1;
  final posted = <String, Map<String, dynamic>?>{};

  Map<String, dynamic> get level => {
    'id': 1,
    'code': 'A1',
    'title': 'Bilow',
    'version': contentVersion,
    'units': [
      {
        'id': 1,
        'number': 1,
        'title': 'Salaanta',
        'lessons': [
          {
            'id': 101,
            'unit_id': 1,
            'title': 'Salaan',
            'items': [
              {'id': 1, 'english': 'Hello', 'somali': 'Haye'},
            ],
          },
        ],
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> get(String path) async {
    if (!online) throw Exception('offline');
    return level;
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (!online) throw Exception('offline');
    posted[path] = body;
    return {
      'user': {'name': 'Server', 'points': 999},
    };
  }
}

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  group('content', () {
    test('downloads once, then opens offline from the phone', () async {
      final api = FakeApi();
      final repo = ApiContentRepository(api, db);
      final first = await repo.getLevel('A1');
      expect(first.units.first.title, 'Salaanta');

      api.online = false;
      final again = await repo.getLevel('A1');
      expect(again.units.first.lessons.first.items.first.english, 'Hello');
    });

    test('a newer version on the server is saved and reported', () async {
      final api = FakeApi();
      var updated = 0;
      final repo = ApiContentRepository(api, db, onUpdated: () => updated++);
      await repo.getLevel('A1');
      api.contentVersion = 2;
      await repo.getLevel('A1'); // returns the saved copy, checks in background
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(updated, 1);
      expect((await db.readContent('level:A1'))!.version, 2);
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

    test('offline events wait on the phone and are sent later', () async {
      final api = FakeApi()..online = false;
      final c = make(api);
      await c.read(syncProvider.notifier).record('star', {'item_id': 1});
      expect(await c.read(syncProvider.notifier).sync(), isFalse);
      expect(await db.countEvents(), 1);
      expect(c.read(syncProvider).pending, 1);

      api.online = true;
      expect(await c.read(syncProvider.notifier).sync(), isTrue);
      expect(await db.countEvents(), 0);
      expect(c.read(syncProvider).pending, 0);
      final sent = api.posted['/progress/sync']!['events'] as List;
      expect((sent.single as Map)['type'], 'star');
    });

    test('the server copy of the stats wins after a sync', () async {
      final c = make(FakeApi());
      await c.read(syncProvider.notifier).record('star', {'item_id': 1});
      await c.read(syncProvider.notifier).sync();
      expect(c.read(progressProvider).points, 999);
      expect(c.read(progressProvider).name, 'Server');
    });
  });

  test('progress survives a restart (saved in the database)', () async {
    final c1 = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    c1.read(progressProvider.notifier).toggleStar(30);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    c1.dispose();

    final c2 = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(c2.dispose);
    c2.read(progressProvider);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(c2.read(progressProvider).starredWords, contains(30));
  });

  test('progress JSON round trip', () {
    final back = UserProgress.fromJson(sampleProgress.toJson());
    expect(back.points, sampleProgress.points);
    expect(back.completed, sampleProgress.completed);
    expect(back.memory[2]!.strength, sampleProgress.memory[2]!.strength);
  });
}
