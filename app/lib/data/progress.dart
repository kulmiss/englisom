import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'local/database_provider.dart';
import 'models.dart';
import 'remote/api_client.dart';
import 'settings.dart';
import 'sync.dart';

/// How well the learner knows one word (spaced repetition).
class WordMemory {
  const WordMemory({required this.strength, required this.dueAt});

  /// 0 = weak, 4 = strong.
  final int strength;

  /// When the word should be reviewed again.
  final DateTime dueAt;

  static const maxStrength = 4;

  /// Days to wait before the next review, by strength.
  static const _gaps = [0, 1, 3, 7, 14];

  WordMemory answered(bool correct, DateTime now) {
    final s = correct ? (strength + 1).clamp(0, maxStrength) : 0;
    return WordMemory(
      strength: s,
      dueAt: now.add(Duration(days: _gaps[s])),
    );
  }
}

/// The learner's progress and stats.
/// The server checks points later; this copy is for showing them fast.
class UserProgress {
  const UserProgress({
    this.name = 'Barte',
    this.avatar = 0,
    this.joinedAt,
    this.points = 0,
    this.streak = 0,
    this.hearts = 5,
    this.maxHearts = 5,
    this.dailyGoal = 30,
    this.todayPoints = 0,
    this.weekPoints = const [0, 0, 0, 0, 0, 0, 0],
    this.streakFreezes = 0,
    this.completed = const {},
    this.learnedWords = const {},
    this.starredWords = const {},
    this.memory = const {},
    this.plusUntil,
    this.nextHeartAt,
  });

  final String name;

  /// Which Geelo avatar the learner picked.
  final int avatar;
  final DateTime? joinedAt;
  final int points;
  final int streak;
  final int hearts;
  final int maxHearts;

  /// Points per day the learner wants to earn.
  final int dailyGoal;
  final int todayPoints;

  /// Points for the last 7 days, oldest first; the last one is today.
  final List<int> weekPoints;
  final int streakFreezes;

  /// Lesson id -> best accuracy (0.0 to 1.0).
  final Map<int, double> completed;
  final Set<int> learnedWords;
  final Set<int> starredWords;

  /// Word id -> how well it is known.
  final Map<int, WordMemory> memory;

  /// When EngliSom Plus ends. Null = free user.
  final DateTime? plusUntil;

  /// When the next heart comes back (null = hearts are full).
  final DateTime? nextHeartAt;

  bool isPlusAt(DateTime now) => plusUntil != null && plusUntil!.isAfter(now);

  int plusDaysLeft(DateTime now) =>
      isPlusAt(now) ? (plusUntil!.difference(now).inHours + 23) ~/ 24 : 0;

  bool get dailyGoalReached => todayPoints >= dailyGoal;

  /// Learned words that are due for review, weakest first.
  List<int> dueWords(DateTime now) {
    final ids = learnedWords.where((id) {
      final m = memory[id];
      return m == null || !m.dueAt.isAfter(now);
    }).toList();
    ids.sort((a, b) => strengthOf(a).compareTo(strengthOf(b)));
    return ids;
  }

  int strengthOf(int wordId) => memory[wordId]?.strength ?? 0;

  /// Same shape as the API's "user" object.
  Map<String, dynamic> toJson() => {
    'name': name,
    'avatar': avatar,
    'joined_at': joinedAt?.toIso8601String(),
    'points': points,
    'streak': streak,
    'hearts': hearts,
    'max_hearts': maxHearts,
    'daily_goal': dailyGoal,
    'today_points': todayPoints,
    'week_points': weekPoints,
    'streak_freezes': streakFreezes,
    'completed': {for (final e in completed.entries) '${e.key}': e.value},
    'learned_words': learnedWords.toList(),
    'starred_words': starredWords.toList(),
    'memory': {
      for (final e in memory.entries)
        '${e.key}': {
          'strength': e.value.strength,
          'due_at': e.value.dueAt.toIso8601String(),
        },
    },
    'plus_until': plusUntil?.toIso8601String(),
    'next_heart_at': nextHeartAt?.toIso8601String(),
  };

  factory UserProgress.fromJson(Map<String, dynamic> j) {
    DateTime? date(Object? v) => v is String ? DateTime.tryParse(v) : null;
    Set<int> ids(Object? v) => {
      for (final x in (v as List? ?? const [])) (x as num).toInt(),
    };
    return UserProgress(
      name: (j['name'] as String?) ?? 'Barte',
      avatar: (j['avatar'] as num?)?.toInt() ?? 0,
      joinedAt: date(j['joined_at']),
      points: (j['points'] as num?)?.toInt() ?? 0,
      streak: (j['streak'] as num?)?.toInt() ?? 0,
      hearts: (j['hearts'] as num?)?.toInt() ?? 5,
      maxHearts: (j['max_hearts'] as num?)?.toInt() ?? 5,
      dailyGoal: (j['daily_goal'] as num?)?.toInt() ?? 30,
      todayPoints: (j['today_points'] as num?)?.toInt() ?? 0,
      weekPoints: [
        for (final x
            in (j['week_points'] as List? ?? const [0, 0, 0, 0, 0, 0, 0]))
          (x as num).toInt(),
      ],
      streakFreezes: (j['streak_freezes'] as num?)?.toInt() ?? 0,
      completed: {
        for (final e in ((j['completed'] as Map?) ?? const {}).entries)
          int.parse('${e.key}'): (e.value as num).toDouble(),
      },
      learnedWords: ids(j['learned_words']),
      starredWords: ids(j['starred_words']),
      memory: {
        for (final e in ((j['memory'] as Map?) ?? const {}).entries)
          int.parse('${e.key}'): WordMemory(
            strength: ((e.value as Map)['strength'] as num).toInt(),
            dueAt: date(e.value['due_at']) ?? DateTime.now(),
          ),
      },
      plusUntil: date(j['plus_until']),
      nextHeartAt: date(j['next_heart_at']),
    );
  }

  UserProgress copyWith({
    String? name,
    int? avatar,
    int? points,
    int? streak,
    int? hearts,
    int? dailyGoal,
    int? todayPoints,
    List<int>? weekPoints,
    int? streakFreezes,
    Map<int, double>? completed,
    Set<int>? learnedWords,
    Set<int>? starredWords,
    Map<int, WordMemory>? memory,
    DateTime? plusUntil,
    DateTime? Function()? nextHeartAt,
  }) => UserProgress(
    name: name ?? this.name,
    avatar: avatar ?? this.avatar,
    joinedAt: joinedAt,
    points: points ?? this.points,
    streak: streak ?? this.streak,
    hearts: hearts ?? this.hearts,
    maxHearts: maxHearts,
    dailyGoal: dailyGoal ?? this.dailyGoal,
    todayPoints: todayPoints ?? this.todayPoints,
    weekPoints: weekPoints ?? this.weekPoints,
    streakFreezes: streakFreezes ?? this.streakFreezes,
    completed: completed ?? this.completed,
    learnedWords: learnedWords ?? this.learnedWords,
    starredWords: starredWords ?? this.starredWords,
    memory: memory ?? this.memory,
    plusUntil: plusUntil ?? this.plusUntil,
    nextHeartAt: nextHeartAt != null ? nextHeartAt() : this.nextHeartAt,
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

/// Sample learner, so the screens have something to show.
final sampleProgress = UserProgress(
  name: 'Amina Xasan',
  avatar: 0,
  joinedAt: DateTime(2026, 12, 1),
  points: 380,
  streak: 8,
  todayPoints: 10,
  weekPoints: const [40, 15, 0, 25, 60, 20, 10],
  completed: const {101: 1.0, 102: 0.8},
  learnedWords: const {1, 2, 3, 4, 5, 6, 7, 8, 9, 10},
  starredWords: const {3, 8},
  memory: {
    1: WordMemory(strength: 3, dueAt: DateTime(2026, 1, 1)),
    2: WordMemory(strength: 1, dueAt: DateTime(2026, 1, 1)),
    3: WordMemory(strength: 2, dueAt: DateTime(2026, 1, 1)),
    4: WordMemory(strength: 4, dueAt: DateTime(2099, 1, 1)),
    5: WordMemory(strength: 4, dueAt: DateTime(2099, 1, 1)),
  },
);

class ProgressNotifier extends Notifier<UserProgress> {
  static const _key = 'progress';

  @override
  UserProgress build() {
    final db = ref.watch(databaseProvider);
    if (db != null) {
      _load();
      listenSelf((_, next) => db.saveValue(_key, jsonEncode(next.toJson())));
    }
    // With a server, start empty until the saved copy or the server loads.
    return ref.watch(apiClientProvider) == null
        ? sampleProgress
        : const UserProgress();
  }

  Future<void> _load() async {
    final raw = await ref.read(databaseProvider)?.readValue(_key);
    if (raw != null) {
      state = UserProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    }
  }

  /// The server's copy wins (it checks and counts the points).
  void applyServer(Map<String, dynamic> user) =>
      state = UserProgress.fromJson(user);

  void _event(String type, Map<String, dynamic> payload) =>
      ref.read(syncProvider.notifier).record(type, payload);

  bool get _plus => state.isPlusAt(DateTime.now());

  Duration get _heartWait =>
      Duration(minutes: ref.read(settingsProvider).heartRefillMinutes);

  /// A wrong answer costs 1 heart (Plus has unlimited hearts).
  void loseHeart() {
    if (_plus || state.hearts == 0) return;
    state = state.copyWith(
      hearts: state.hearts - 1,
      nextHeartAt: () => state.nextHeartAt ?? DateTime.now().add(_heartWait),
    );
  }

  /// Gives back hearts whose wait time has passed.
  void refillHearts([DateTime? at]) {
    final now = at ?? DateTime.now();
    var next = state.nextHeartAt;
    var hearts = state.hearts;
    while (next != null && !next.isAfter(now) && hearts < state.maxHearts) {
      hearts++;
      next = hearts < state.maxHearts ? next.add(_heartWait) : null;
    }
    if (hearts >= state.maxHearts) next = null;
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
    );
    _event('shop_buy', {'item': 'heart_refill'});
    return true;
  }

  /// Buys a streak freeze with points.
  bool buyStreakFreeze() {
    final price = ref.read(settingsProvider).streakFreezePrice;
    if (state.points < price) return false;
    state = state.copyWith(
      points: state.points - price,
      streakFreezes: state.streakFreezes + 1,
    );
    _event('shop_buy', {'item': 'streak_freeze'});
    return true;
  }

  /// Updates how well a word is known after an answer.
  void recordAnswer(int wordId, bool correct, [DateTime? at]) {
    final now = at ?? DateTime.now();
    final old = state.memory[wordId] ?? WordMemory(strength: 0, dueAt: now);
    state = state.copyWith(
      memory: {...state.memory, wordId: old.answered(correct, now)},
    );
  }

  /// Saves a finished lesson. Returns true if the daily goal was
  /// reached by this lesson (to show the celebration).
  /// A negative [lessonId] is a review set: it is not saved as a lesson.
  bool finishLesson({
    required int lessonId,
    required double accuracy,
    required int points,
    required Iterable<int> wordIds,
    List<Map<String, dynamic>> answers = const [],
    int seconds = 0,
  }) {
    _event('lesson_finished', {
      'lesson_id': lessonId,
      'answers': answers,
      'seconds': seconds,
      'points_shown': points,
    });
    final wasReached = state.dailyGoalReached;
    final retry = state.completed.containsKey(lessonId) || lessonId < 0;
    final best = state.completed[lessonId] ?? 0;
    final firstToday = state.todayPoints == 0;
    final week = [...state.weekPoints];
    if (week.isNotEmpty) week[week.length - 1] += points;
    state = state.copyWith(
      points: state.points + points,
      todayPoints: state.todayPoints + points,
      weekPoints: week,
      streak: firstToday ? state.streak + 1 : state.streak,
      completed: lessonId < 0
          ? null
          : {...state.completed, lessonId: accuracy > best ? accuracy : best},
      learnedWords: {...state.learnedWords, ...wordIds},
    );
    // Practicing gives back 1 heart.
    if (retry) _addHeart();
    return !wasReached && state.dailyGoalReached;
  }

  void toggleStar(int wordId) {
    final s = {...state.starredWords};
    final starred = !s.contains(wordId);
    starred ? s.add(wordId) : s.remove(wordId);
    state = state.copyWith(starredWords: s);
    _event('star', {'item_id': wordId, 'starred': starred});
  }

  void setDailyGoal(int points) {
    state = state.copyWith(dailyGoal: points);
    _event('profile', {'daily_goal': points});
  }

  void setAvatar(int avatar) {
    state = state.copyWith(avatar: avatar);
    _event('profile', {'avatar': avatar});
  }

  void setName(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    state = state.copyWith(name: n);
    _event('profile', {'name': n});
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, UserProgress>(
  ProgressNotifier.new,
);
