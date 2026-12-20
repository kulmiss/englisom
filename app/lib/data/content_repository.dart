import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/app_database.dart';
import 'local/database_provider.dart';
import 'mock/mock_content.dart';
import 'models.dart';
import 'remote/api_client.dart';

/// Gives the app its lessons.
abstract class ContentRepository {
  Future<Level> getLevel(String code);
}

/// Sample content, used when there is no API_URL.
class MockContentRepository implements ContentRepository {
  @override
  Future<Level> getLevel(String code) async => mockLevel;
}

/// Offline first: opens the saved copy at once, then checks the server
/// for a newer version in the background. [onUpdated] runs when new
/// content was saved, so the screens reload it.
class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this.api, this.db, {this.onUpdated});

  final ApiClient api;
  final AppDatabase? db;
  final void Function()? onUpdated;

  @override
  Future<Level> getLevel(String code) async {
    final key = 'level:$code';
    final cached = await db?.readContent(key);
    if (cached != null) {
      _refresh(code, key, cached.version);
      return Level.fromJson(jsonDecode(cached.json) as Map<String, dynamic>);
    }
    final json = await api.get('/content/levels/$code');
    await db?.saveContent(key, jsonEncode(json), _version(json));
    return Level.fromJson(json);
  }

  Future<void> _refresh(String code, String key, int have) async {
    try {
      final json = await api.get('/content/levels/$code');
      final v = _version(json);
      if (v == have) return;
      await db?.saveContent(key, jsonEncode(json), v);
      onUpdated?.call();
    } catch (_) {
      // Offline: keep using the saved copy.
    }
  }

  int _version(Map<String, dynamic> json) => (json['version'] as int?) ?? 0;
}

final contentRepositoryProvider = Provider<ContentRepository>((ref) {
  final api = ref.watch(apiClientProvider);
  if (api == null) return MockContentRepository();
  return ApiContentRepository(
    api,
    ref.watch(databaseProvider),
    onUpdated: () => ref.invalidate(levelProvider),
  );
});

/// The current level (A1 for v1).
final FutureProvider<Level> levelProvider = FutureProvider<Level>(
  (ref) => ref.watch(contentRepositoryProvider).getLevel('A1'),
);
