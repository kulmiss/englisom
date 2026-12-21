import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Downloaded content (a level with its units, lessons and words) as JSON.
/// One row per level, so a whole level opens with one fast read.
class ContentCache extends Table {
  TextColumn get key => text()();
  TextColumn get json => text()();
  IntColumn get version => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Things the learner did offline, waiting to be sent to the server.
class PendingEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()();
  TextColumn get payload => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// Small saved values, like the learner's progress snapshot.
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// The phone's offline database (SQLite, through Drift).
@DriftDatabase(tables: [ContentCache, PendingEvents, KeyValues])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'englisom'));

  @override
  int get schemaVersion => 1;

  // Content

  Future<ContentCacheData?> readContent(String key) =>
      (select(contentCache)..where((t) => t.key.equals(key))).getSingleOrNull();

  Future<void> saveContent(String key, String json, int version) =>
      into(contentCache).insertOnConflictUpdate(
        ContentCacheCompanion.insert(
          key: key,
          json: json,
          version: Value(version),
          updatedAt: DateTime.now(),
        ),
      );

  // Pending events (offline progress)

  Future<int> addEvent(String type, String payload) =>
      into(pendingEvents).insert(
        PendingEventsCompanion.insert(
          type: type,
          payload: payload,
          createdAt: DateTime.now(),
        ),
      );

  Future<List<PendingEvent>> allEvents() =>
      (select(pendingEvents)..orderBy([(t) => OrderingTerm.asc(t.id)])).get();

  Future<int> countEvents() async {
    final c = pendingEvents.id.count();
    final row = await (selectOnly(pendingEvents)..addColumns([c])).getSingle();
    return row.read(c) ?? 0;
  }

  Future<void> deleteEvents(List<int> ids) =>
      (delete(pendingEvents)..where((t) => t.id.isIn(ids))).go();

  Future<void> deleteEventsUpTo(int id) => (delete(
    pendingEvents,
  )..where((t) => t.id.isSmallerOrEqualValue(id))).go();

  // Key-values

  Future<String?> readValue(String key) async => (await (select(
    keyValues,
  )..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> saveValue(String key, String value) => into(
    keyValues,
  ).insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));

  /// Logout: remove the learner's data (content stays for offline use).
  Future<void> clearUserData() async {
    await delete(pendingEvents).go();
    await delete(keyValues).go();
  }
}
