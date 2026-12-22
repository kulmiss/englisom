import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/so.dart';
import 'app_prefs.dart';

/// What a daily quest counts.
enum QuestKind { lessons, perfect, correct, review, words }

/// One quest for today, e.g. "Finish 2 lessons".
class Quest {
  const Quest(this.kind, this.target);
  final QuestKind kind;
  final int target;

  /// The quest's text in Somali, with the number filled in.
  String get title => switch (kind) {
    QuestKind.lessons => So.questLessons(target),
    QuestKind.perfect => So.questPerfect(target),
    QuestKind.correct => So.questCorrect(target),
    QuestKind.review => So.questReview(target),
    QuestKind.words => So.questWords(target),
  };
}

/// Today's counts for the quests. Kept on the phone only, so quests work
/// offline. A new day starts again from zero.
class QuestDay {
  const QuestDay({required this.day, this.counts = const {}});

  /// The date as yyyy-mm-dd, in the phone's time zone.
  final String day;
  final Map<QuestKind, int> counts;

  int count(QuestKind k) => counts[k] ?? 0;

  /// The three quests for this day. They change every day, the same for
  /// every learner, and never repeat a kind on one day.
  List<Quest> get quests => questsFor(day);

  int progressOf(Quest q) => count(q.kind).clamp(0, q.target);
  bool isDone(Quest q) => count(q.kind) >= q.target;
  int get doneCount => quests.where(isDone).length;
  bool get allDone => doneCount == quests.length;

  QuestDay add(Map<QuestKind, int> more) => QuestDay(
    day: day,
    counts: {
      ...counts,
      for (final e in more.entries) e.key: count(e.key) + e.value,
    },
  );

  Map<String, dynamic> toJson() => {
    'day': day,
    'counts': {for (final e in counts.entries) e.key.name: e.value},
  };

  factory QuestDay.fromJson(Map<String, dynamic> j) => QuestDay(
    day: j['day'] as String,
    counts: {
      for (final e in ((j['counts'] as Map?) ?? const {}).entries)
        for (final k in QuestKind.values)
          if (k.name == e.key) k: (e.value as num).toInt(),
    },
  );
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Small goals, so a short lesson or two can finish them.
const _pool = [
  Quest(QuestKind.lessons, 2),
  Quest(QuestKind.correct, 15),
  Quest(QuestKind.perfect, 1),
  Quest(QuestKind.words, 5),
  Quest(QuestKind.review, 1),
];

/// Picks 3 different quests for [day] (yyyy-mm-dd).
List<Quest> questsFor(String day) {
  final p = day.split('-').map(int.parse).toList();
  final n = DateTime.utc(p[0], p[1], p[2]).millisecondsSinceEpoch ~/ 86400000;
  return [
    for (final step in const [0, 1, 3]) _pool[(n + step) % _pool.length],
  ];
}

class QuestsNotifier extends Notifier<QuestDay> {
  static const _key = 'quests';

  /// For tests: the clock.
  DateTime Function() now = DateTime.now;

  @override
  QuestDay build() {
    final today = dayKey(now());
    final raw = ref.watch(sharedPrefsProvider)?.getString(_key);
    if (raw != null) {
      try {
        final saved = QuestDay.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        );
        if (saved.day == today) return saved;
      } catch (_) {
        // A broken saved copy just starts the day again.
      }
    }
    return QuestDay(day: today);
  }

  /// Starts a new day if the date changed (the app may stay open overnight).
  void refresh() {
    final today = dayKey(now());
    if (state.day != today) _save(QuestDay(day: today));
  }

  /// Counts a finished lesson or review set.
  void lessonFinished({
    required bool isReview,
    required bool perfect,
    required int correct,
    required int newWords,
  }) {
    refresh();
    _save(
      state.add({
        if (isReview) QuestKind.review: 1 else QuestKind.lessons: 1,
        if (perfect && !isReview) QuestKind.perfect: 1,
        QuestKind.correct: correct,
        QuestKind.words: newWords,
      }),
    );
  }

  /// Today's quests from zero (a different learner signed in).
  void clear() => _save(QuestDay(day: dayKey(now())));

  /// The quests to show now. After midnight this is a new, empty day even
  /// before [refresh] runs.
  QuestDay get today {
    final d = dayKey(now());
    return state.day == d ? state : QuestDay(day: d);
  }

  void _save(QuestDay d) {
    state = d;
    ref.read(sharedPrefsProvider)?.setString(_key, jsonEncode(d.toJson()));
  }
}

final questsProvider = NotifierProvider<QuestsNotifier, QuestDay>(
  QuestsNotifier.new,
);
