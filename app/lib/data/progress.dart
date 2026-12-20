import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models.dart';
import 'settings.dart';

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
    this.nextHeartAt,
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

  /// When the next heart comes back (null = hearts are full).
  final DateTime? nextHeartAt;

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
    DateTime? Function()? nextHeartAt,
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
    nextHeartAt: nextHeartAt != null ? nextHeartAt() : this.nextHeartAt,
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

  bool get _plus => state.isPlusAt(DateTime.now());

  /// A wrong answer costs 1 heart (Plus has unlimited hearts).
  void loseHeart() {
    if (_plus || state.hearts == 0) return;
    final wait = Duration(
      minutes: ref.read(settingsProvider).heartRefillMinutes,
    );
    state = state.copyWith(
      hearts: state.hearts - 1,
      nextHeartAt: () => state.nextHeartAt ?? DateTime.now().add(wait),
    );
  }

  /// Gives back hearts whose wait time has passed.
  void refillHearts([DateTime? at]) {
    final now = at ?? DateTime.now();
    var next = state.nextHeartAt;
    var hearts = state.hearts;
    final wait = Duration(
      minutes: ref.read(settingsProvider).heartRefillMinutes,
    );
    while (next != null && !next.isAfter(now) && hearts < state.maxHearts) {
      hearts++;
      next = hearts < state.maxHearts ? next.add(wait) : null;
    }
    if (hearts == state.maxHearts) next = null;
    state = state.copyWith(hearts: hearts, nextHeartAt: () => next);
  }

  void _addHeart() {
    final full = state.hearts + 1 >= state.maxHearts;
    state = state.copyWith(
      hearts: full ? state.maxHearts : state.hearts + 1,
      nextHeartAt: full ? () => null : null,
    );
  }

  /// Fills all hearts with points. Returns false if there are not enough.
  bool buyHeartRefill() {
    final price = ref.read(settingsProvider).heartRefillPrice;
    if (state.points < price || state.hearts >= state.maxHearts) return false;
    state = state.copyWith(
      points: state.points - price,
      hearts: state.maxHearts,
      nextHeartAt: () => null,
      unsyncedChanges: state.unsyncedChanges + 1,
    );
    return true;
  }

  /// Buys a streak freeze with points.
  bool buyStreakFreeze() {
    final price = ref.read(settingsProvider).streakFreezePrice;
    if (state.points < price) return false;
    state = state.copyWith(
      points: state.points - price,
      streakFreezes: state.streakFreezes + 1,
      unsyncedChanges: state.unsyncedChanges + 1,
    );
    return true;
  }

  /// Saves a finished lesson. Returns true if the daily goal was
  /// reached by this lesson (to show the celebration).
  bool finishLesson({
    required int lessonId,
    required double accuracy,
    required int points,
    required Iterable<int> wordIds,
  }) {
    final wasReached = state.dailyGoalReached;
    final retry = state.completed.containsKey(lessonId);
    final best = state.completed[lessonId] ?? 0;
    final firstToday = state.todayPoints == 0;
    state = state.copyWith(
      points: state.points + points,
      todayPoints: state.todayPoints + points,
      streak: firstToday ? state.streak + 1 : state.streak,
      completed: {
        ...state.completed,
        lessonId: accuracy > best ? accuracy : best,
      },
      learnedWords: {...state.learnedWords, ...wordIds},
      unsyncedChanges: state.unsyncedChanges + 1,
    );
    // Practicing an old lesson gives back 1 heart.
    if (retry) _addHeart();
    return !wasReached && state.dailyGoalReached;
  }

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
