import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth.dart';
import 'local/database_provider.dart';
import 'progress.dart';
import 'remote/api_client.dart';

/// Something the learner did, saved first on the phone and sent to the
/// server when there is internet.
///
/// Two kinds:
/// - [attempt]: a finished lesson or review, sent in a batch to POST /sync.
///   The server checks the answers and counts the points.
/// - [call]: one API call (star a word, change the profile), sent as is.
class SyncEvent {
  const SyncEvent(this.id, this.type, this.payload);
  final int id;
  final String type;
  final Map<String, dynamic> payload;

  static const attempt = 'attempt';
  static const call = 'call';
}

class SyncState {
  const SyncState({this.pending = 0, this.syncing = false});

  /// Events not on the server yet.
  final int pending;
  final bool syncing;
}

/// A random id (UUID v4) so the server can ignore an attempt sent twice.
String newClientId([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

class SyncNotifier extends Notifier<SyncState> {
  final _memory = <SyncEvent>[];
  int _nextId = 1;

  /// Goes up with each new event. When it changed while the server was
  /// answering, that answer is already old and must not be shown.
  int _changes = 0;

  /// The server takes at most 50 attempts per call.
  static const batchSize = 50;

  /// How often one sync starts again because something new was saved.
  static const maxRounds = 5;

  @override
  SyncState build() {
    // Built again after sign out: events kept in memory go too.
    _memory.clear();
    _loadCount();
    return const SyncState();
  }

  Future<void> _loadCount() async {
    final db = ref.read(databaseProvider);
    if (db == null) return;
    final n = await db.countEvents();
    state = SyncState(pending: n, syncing: state.syncing);
  }

  /// The time zone sent since the app started.
  String? _zoneSent;

  /// The server counts days (streak, goal, quiet nights) in the learner's
  /// time zone. Tell it when the phone moved to another one.
  Future<void> _sendTimezone(ApiClient api, Object? serverZone) async {
    final zone = await ref.read(phoneTimezoneProvider)();
    if (zone == null || zone == serverZone || zone == _zoneSent) return;
    try {
      await api.send('PATCH', '/me', {'timezone': zone});
      _zoneSent = zone;
    } catch (_) {
      // Not important enough to stop the sync; tried again next time.
    }
  }

  /// Saves an event on the phone. Never fails when offline.
  Future<void> record(String type, Map<String, dynamic> payload) async {
    _changes++;
    final db = ref.read(databaseProvider);
    if (db == null) {
      _memory.add(SyncEvent(_nextId++, type, payload));
    } else {
      await db.addEvent(type, jsonEncode(payload));
    }
    state = SyncState(pending: state.pending + 1, syncing: state.syncing);
  }

  /// A finished lesson or review set.
  Future<void> recordAttempt({
    required String kind,
    int? lessonId,
    int? unitId,
    required List<Map<String, dynamic>> answers,
    DateTime? finishedAt,
    bool abandoned = false,
  }) => record(SyncEvent.attempt, {
    'client_id': newClientId(),
    'kind': kind,
    'lesson_id': ?lessonId,
    'unit_id': ?unitId,
    if (abandoned) 'abandoned': true,
    'finished_at': (finishedAt ?? DateTime.now()).toUtc().toIso8601String(),
    'answers': answers,
  });

  /// An API call to send when online.
  Future<void> recordCall(
    String method,
    String path,
    Map<String, dynamic> body,
  ) => record(SyncEvent.call, {'method': method, 'path': path, 'body': body});

  Future<List<SyncEvent>> _events() async {
    final db = ref.read(databaseProvider);
    if (db == null) return [..._memory];
    return [
      for (final e in await db.allEvents())
        SyncEvent(e.id, e.type, jsonDecode(e.payload) as Map<String, dynamic>),
    ];
  }

  Future<void> _remove(List<int> ids) async {
    final db = ref.read(databaseProvider);
    if (db == null) {
      _memory.removeWhere((e) => ids.contains(e.id));
    } else {
      await db.deleteEvents(ids);
    }
  }

  Future<int> _count() async {
    final db = ref.read(databaseProvider);
    return db == null ? _memory.length : db.countEvents();
  }

  /// [before]: the value of [_changes] when this round started.
  Future<void> _sendAttempts(
    ApiClient api,
    List<SyncEvent> batch,
    int before,
  ) async {
    final res = await api.post('/sync', {
      'attempts': [for (final e in batch) e.payload],
    });
    await _remove([for (final e in batch) e.id]);
    final user = res['user'];
    // A lesson finished meanwhile is not in this answer: keep the phone's
    // numbers, the next round brings the right ones.
    if (user is Map<String, dynamic> && before == _changes) {
      ref.read(progressProvider.notifier).applyUser(user);
    }
  }

  /// Sends every saved event once, oldest first.
  Future<void> _sendEvents(ApiClient api, int before) async {
    final events = await _events();
    state = SyncState(pending: events.length, syncing: true);
    // 1. Finished lessons, in batches.
    final attempts = events.where((e) => e.type == SyncEvent.attempt).toList();
    for (var i = 0; i < attempts.length; i += batchSize) {
      final batch = attempts.skip(i).take(batchSize).toList();
      try {
        await _sendAttempts(api, batch, before);
      } catch (err) {
        if (!isServerRefusal(err)) rethrow;
        // The server refused the batch (422). Send each one alone, so
        // one bad attempt cannot block the others forever.
        for (final e in batch) {
          try {
            await _sendAttempts(api, [e], before);
          } catch (one) {
            if (!isServerRefusal(one)) rethrow;
            await _remove([e.id]);
          }
        }
      }
    }
    // 2. Other calls, one by one, in order.
    for (final e in events.where((e) => e.type == SyncEvent.call)) {
      try {
        await api.send(
          e.payload['method'] as String,
          e.payload['path'] as String,
          (e.payload['body'] as Map?)?.cast<String, dynamic>(),
        );
      } catch (err) {
        // The server said no (for example the word was removed):
        // drop it. No internet: stop and try later.
        if (!isServerRefusal(err)) rethrow;
      }
      await _remove([e.id]);
    }
  }

  /// Sends saved events to the server, oldest first, then loads the
  /// server's copy of the progress. Returns true when nothing is left.
  /// Safe to call often: it does nothing when offline or already syncing.
  Future<bool> sync() async {
    final api = ref.read(apiClientProvider);
    if (api == null || ref.read(authTokenProvider) == null) return false;
    if (state.syncing) return false;
    // Mark "syncing" before the first await, so two calls never run together.
    state = SyncState(pending: state.pending, syncing: true);
    final progress = ref.read(progressProvider.notifier);
    try {
      // Something may be saved while this runs (a lesson that ends on a slow
      // network). Then go round again, so the server's copy never hides it.
      for (var round = 0; round < maxRounds; round++) {
        final before = _changes;
        await _sendEvents(api, before);
        final fresh = await progress.fetchFromServer();
        if (before != _changes) continue;
        // The server's copy wins.
        if (fresh != null) {
          progress.applyFetched(fresh);
          await _sendTimezone(api, fresh.user['timezone']);
        }
        break;
      }
      final left = await _count();
      state = SyncState(pending: left);
      return left == 0;
    } catch (err) {
      // The sign-in ended (token expired or removed): forget the token, so
      // the app asks to sign in again. The saved results stay on the phone
      // and are sent after the next sign-in.
      if (isSignedOut(err)) {
        await ref.read(tokenStoreProvider).delete();
        ref.read(authTokenProvider.notifier).set(null);
      }
      state = SyncState(pending: await _count());
      return false;
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  SyncNotifier.new,
);
