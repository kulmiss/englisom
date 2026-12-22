import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/database_provider.dart';

/// Words the learner got wrong, for "practice your mistakes".
/// Word id -> how many wrong answers still need fixing (1 to [maxCount]).
/// Kept only on this phone: it is free practice, so the server does not
/// need it.
class MistakesNotifier extends Notifier<Map<int, int>> {
  static const _key = 'mistakes';

  /// A word needs at most this many right answers to leave the list.
  static const maxCount = 3;

  /// The list keeps at most this many words (the oldest go first).
  static const maxWords = 60;

  @override
  Map<int, int> build() {
    final db = ref.watch(databaseProvider);
    if (db != null) {
      _load();
      listenSelf((_, next) => db.saveValue(_key, jsonEncode(_toJson(next))));
    }
    return const {};
  }

  Future<void> _load() async {
    final raw = await ref.read(databaseProvider)?.readValue(_key);
    if (raw == null) return;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      state = {
        for (final e in m.entries) int.parse(e.key): (e.value as num).toInt(),
      };
    } on Object {
      // A broken saved copy is not worth crashing for: start empty.
    }
  }

  static Map<String, int> _toJson(Map<int, int> m) => {
    for (final e in m.entries) '${e.key}': e.value,
  };

  /// Wrong: the word goes (back) to the end of the list, one count higher.
  /// Right: one count lower; at 0 the word leaves the list.
  void record(int wordId, bool correct) {
    final old = state[wordId] ?? 0;
    if (correct && old == 0) return;
    final next = {...state}..remove(wordId);
    if (!correct) {
      next[wordId] = (old + 1).clamp(1, maxCount);
      while (next.length > maxWords) {
        next.remove(next.keys.first);
      }
    } else if (old > 1) {
      next[wordId] = old - 1;
    }
    state = next;
  }

  /// Word ids to practice: most mistakes first, then the newest.
  static List<int> ordered(Map<int, int> m) {
    final ids = m.keys.toList().reversed.toList();
    // A stable sort keeps the newest first among equal counts.
    mergeSort(ids, (a, b) => m[b]!.compareTo(m[a]!));
    return ids;
  }
}

/// Simple stable sort (List.sort is not stable).
void mergeSort<T>(List<T> list, int Function(T, T) compare) {
  if (list.length < 2) return;
  final mid = list.length ~/ 2;
  final a = list.sublist(0, mid);
  final b = list.sublist(mid);
  mergeSort(a, compare);
  mergeSort(b, compare);
  var i = 0, j = 0, k = 0;
  while (i < a.length && j < b.length) {
    list[k++] = compare(b[j], a[i]) < 0 ? b[j++] : a[i++];
  }
  while (i < a.length) {
    list[k++] = a[i++];
  }
  while (j < b.length) {
    list[k++] = b[j++];
  }
}

final mistakesProvider = NotifierProvider<MistakesNotifier, Map<int, int>>(
  MistakesNotifier.new,
);
