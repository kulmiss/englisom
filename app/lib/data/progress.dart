import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';

/// The learner's progress and stats.
/// The server checks points later; this copy is for showing them fast.
class UserProgress {
  const UserProgress({
    this.name = 'Barte',
    this.points = 0,
    this.streak = 0,
    this.hearts = 5,
    this.maxHearts = 5,
    this.dailyGoal = 30,
    this.todayPoints = 0,
    this.streakFreezes = 0,
    this.completed = const {},
    this.learnedWords = const {},
    this.starredWords = const {},
    this.plusUntil,
    this.unsyncedChanges = 0,
  });

  final String name;
  final int points;
  final int streak;
  final int hearts;
  final int maxHearts;

  /// Points per day the learner wants to earn.
  final int dailyGoal;
  final int todayPoints;
  final int streakFreezes;

  /// Lesson id -> best accuracy (0.0 to 1.0).
  final Map<int, double> completed;
  final Set<int> learnedWords;
  final Set<int> starredWords;

  /// When EngliSom Plus ends. Null = free user.
  final DateTime? plusUntil;

  /// Changes made offline that are not on the server yet.
  final int unsyncedChanges;

  bool isPlusAt(DateTime now) => plusUntil != null && plusUntil!.isAfter(now);

  int plusDaysLeft(DateTime now) =>
      isPlusAt(now) ? (plusUntil!.difference(now).inHours + 23) ~/ 24 : 0;

  bool get dailyGoalReached => todayPoints >= dailyGoal;

  UserProgress copyWith({
    String? name,
    int? points,
    int? streak,
    int? hearts,
    int? dailyGoal,
    int? todayPoints,
    int? streakFreezes,
    Map<int, double>? completed,
    Set<int>? learnedWords,
    Set<int>? starredWords,
    DateTime? plusUntil,
    int? unsyncedChanges,
  }) => UserProgress(
    name: name ?? this.name,
    points: points ?? this.points,
    streak: streak ?? this.streak,
    hearts: hearts ?? this.hearts,
    maxHearts: maxHearts,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    todayPoints: todayPoints ?? this.todayPoints,
    streakFreezes: streakFreezes ?? this.streakFreezes,
    completed: completed ?? this.completed,
    learnedWords: learnedWords ?? this.learnedWords,
    starredWords: starredWords ?? this.starredWords,
    plusUntil: plusUntil ?? this.plusUntil,
    unsyncedChanges: unsyncedChanges ?? this.unsyncedChanges,
  );
}

/// Works out which lessons are done, which one is next, and which are locked.
/// Lessons unlock in order across all units.
Map<int, LessonState> lessonStates(Level level, UserProgress p) {
  final result = <int, LessonState>{};
  var currentGiven = false;
  for (final unit in level.units) {
    for (final lesson in unit.lessons) {
      if (p.completed.containsKey(lesson.id)) {
        result[lesson.id] = LessonState.done;
      } else if (!currentGiven) {
        result[lesson.id] = LessonState.current;
        currentGiven = true;
      } else {
        result[lesson.id] = LessonState.locked;
      }
    }
  }
  return result;
}

class ProgressNotifier extends Notifier<UserProgress> {
  @override
  UserProgress build() => const UserProgress(
    // Sample learner, so the screens have something to show.
    name: 'Xaliimo',
    points: 380,
    streak: 8,
    todayPoints: 10,
    completed: {101: 1.0, 102: 0.8},
    learnedWords: {1, 2, 3, 4, 5, 6, 7, 8, 9, 10},
    starredWords: {3, 8},
  );

  void toggleStar(int wordId) {
    final s = {...state.starredWords};
    s.contains(wordId) ? s.remove(wordId) : s.add(wordId);
    state = state.copyWith(
      starredWords: s,
      unsyncedChanges: state.unsyncedChanges + 1,
    );
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, UserProgress>(
  ProgressNotifier.new,
);
