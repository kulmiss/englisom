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

/// Offline first, with the backend's unit packs:
/// - GET /course gives the map (units, lessons, pack_version).
/// - GET /units/{id}/pack gives one unit with its words, for offline use.
/// Saved copies open at once; the server is checked in the background,
/// and only units whose pack_version changed are downloaded again.
class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this.api, this.db, {this.onUpdated});

  final ApiClient api;
  final AppDatabase? db;

  /// Runs when new content was saved, so the screens reload it.
  final void Function()? onUpdated;

  /// Packs kept in memory when there is no database (tests).
  final _memory = <String, String>{};

  static const _courseKey = 'course';
  static String _packKey(int unitId) => 'pack:$unitId';

  @override
  Future<Level> getLevel(String code) async {
    final cached = await _read(_courseKey);
    if (cached != null) {
      _refresh(code);
      return _assemble(code, cached);
    }
    await _download(code);
    final course = await _read(_courseKey);
    return _assemble(code, course!);
  }

  Future<void> _refresh(String code) async {
    try {
      if (await _download(code)) onUpdated?.call();
    } catch (_) {
      // Offline: keep using the saved copy.
    }
  }

  /// Gets the course and any unit packs that are new or changed.
  /// Returns true when something was saved.
  Future<bool> _download(String code) async {
    final course = await api.get('/course');
    final level = _levelJson(course, code);
    var changed = false;
    for (final u in (level['units'] as List? ?? const [])) {
      final unit = u as Map<String, dynamic>;
      final id = (unit['id'] as num).toInt();
      final version = unit['pack_version'] as String?;
      final have = await _read(_packKey(id));
      final haveVersion = have == null
          ? null
          : (jsonDecode(have) as Map<String, dynamic>)['pack_version'];
      if (have != null && haveVersion == version) continue;
      try {
        final pack = await api.get('/units/$id/pack');
        await _save(_packKey(id), jsonEncode(pack));
        changed = true;
      } catch (_) {
        // This unit stays as it was; it is tried again next time.
      }
    }
    final courseJson = jsonEncode(course);
    if (await _read(_courseKey) != courseJson) {
      await _save(_courseKey, courseJson);
      changed = true;
    }
    return changed;
  }

  Map<String, dynamic> _levelJson(Map<String, dynamic> course, String code) {
    final levels = (course['levels'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    return levels.firstWhere(
      (l) => l['code'] == code,
      orElse: () => levels.isEmpty ? const {'units': []} : levels.first,
    );
  }

  /// Builds the level from the map plus every downloaded pack.
  Future<Level> _assemble(String code, String courseJson) async {
    final levelJson = _levelJson(
      jsonDecode(courseJson) as Map<String, dynamic>,
      code,
    );
    final level = Level.fromJson({
      'id': levelJson['id'] ?? 0,
      'code': levelJson['code'] ?? code,
      ...levelJson,
    });
    final units = <Unit>[];
    for (final u in level.units) {
      final pack = await _read(_packKey(u.id));
      units.add(
        pack == null
            ? u
            : Unit.fromJson(
                jsonDecode(pack) as Map<String, dynamic>,
                number: u.number,
              ),
      );
    }
    return level.withUnits(units);
  }

  Future<String?> _read(String key) async =>
      db == null ? _memory[key] : (await db!.readContent(key))?.json;

  Future<void> _save(String key, String json) async {
    if (db == null) {
      _memory[key] = json;
    } else {
      await db!.saveContent(key, json, 0);
    }
  }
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

/// The 1 lesson a learner can try before signing in (GET /trial-lesson).
final trialLessonProvider = FutureProvider<Lesson>((ref) async {
  final api = ref.watch(apiClientProvider);
  if (api == null) return mockLevel.units.first.lessons.first;
  final res = await api.get('/trial-lesson');
  return Lesson.fromJson(
    res['lesson'] as Map<String, dynamic>,
    unitId: (res['unit_id'] as num).toInt(),
  );
});
