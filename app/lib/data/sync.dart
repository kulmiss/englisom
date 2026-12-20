import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/database_provider.dart';
import 'progress.dart';
import 'remote/api_client.dart';

/// What the learner did, saved first on the phone and sent to the
/// server when there is internet. The server checks and counts points.
class SyncEvent {
  const SyncEvent(this.id, this.type, this.payload, this.at);
  final int id;
  final String type;
  final Map<String, dynamic> payload;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'payload': payload,
    'at': at.toUtc().toIso8601String(),
  };
}

class SyncState {
  const SyncState({this.pending = 0, this.syncing = false});

  /// Events not on the server yet.
  final int pending;
  final bool syncing;
}

class SyncNotifier extends Notifier<SyncState> {
  final _memory = <SyncEvent>[];
  int _nextId = 1;

  @override
  SyncState build() {
    _loadCount();
    return const SyncState();
  }

  Future<void> _loadCount() async {
    final db = ref.read(databaseProvider);
    if (db == null) return;
    final n = await db.countEvents();
    state = SyncState(pending: n, syncing: state.syncing);
  }

  /// Saves an event on the phone. Never fails when offline.
  Future<void> record(String type, Map<String, dynamic> payload) async {
    final db = ref.read(databaseProvider);
    if (db == null) {
      _memory.add(SyncEvent(_nextId++, type, payload, DateTime.now()));
    } else {
      await db.addEvent(type, jsonEncode(payload));
    }
    state = SyncState(pending: state.pending + 1, syncing: state.syncing);
  }

  Future<List<SyncEvent>> _events() async {
    final db = ref.read(databaseProvider);
    if (db == null) return [..._memory];
    return [
      for (final e in await db.allEvents())
        SyncEvent(
          e.id,
          e.type,
          jsonDecode(e.payload) as Map<String, dynamic>,
          e.createdAt,
        ),
    ];
  }

  /// Sends saved events to the server. Returns true when all were sent.
  /// Safe to call often: it does nothing when offline or already syncing.
  Future<bool> sync() async {
    final api = ref.read(apiClientProvider);
    if (api == null || ref.read(authTokenProvider) == null) return false;
    if (state.syncing) return false;
    final events = await _events();
    if (events.isEmpty) return true;
    state = SyncState(pending: events.length, syncing: true);
    try {
      final res = await api.post('/progress/sync', {
        'events': [for (final e in events) e.toJson()],
      });
      final lastId = events.last.id;
      final db = ref.read(databaseProvider);
      if (db == null) {
        _memory.removeWhere((e) => e.id <= lastId);
      } else {
        await db.deleteEventsUpTo(lastId);
      }
      final user = res['user'];
      if (user is Map<String, dynamic>) {
        ref.read(progressProvider.notifier).applyServer(user);
      }
      final left = db == null ? _memory.length : await db.countEvents();
      state = SyncState(pending: left);
      return left == 0;
    } catch (_) {
      // No internet or server error: try again later.
      state = SyncState(pending: events.length);
      return false;
    }
  }
}

final syncProvider = NotifierProvider<SyncNotifier, SyncState>(
  SyncNotifier.new,
);
