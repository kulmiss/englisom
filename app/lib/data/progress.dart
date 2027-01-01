import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/l10n/so.dart';
import 'app_prefs.dart';
import 'content_repository.dart';
import 'local/database_provider.dart';
import 'models.dart';
import 'remote/api_client.dart';
import 'settings.dart';
import 'sync.dart';

/// How well the learner knows one word (spaced repetition).
class WordMemory {
  const WordMemory({required this.strength, required this.dueAt});

  /// 0 = weak, 7 = strong (the server's "box").
  final int strength;

  /// When the word should be reviewed again.
  final DateTime dueAt;

  static const maxStrength = 7;

  /// Days to wait before the next review, by strength.
  /// The same as the server (SpacedRepetition::INTERVALS), so a review
  /// made offline counts on the server too.
  static const _gaps = [0, 1, 3, 7, 14, 30, 60, 120];

  /// Right: one box up. Wrong: half the boxes, but at least box 1
  /// (the same rule as the server).
  WordMemory answered(bool correct, DateTime now) {
    final s = correct
        ? (strength + 1).clamp(0, maxStrength)
        : (strength ~/ 2).clamp(1, maxStrength);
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
    this.passedUnits = const {},
    this.learnedWords = const {},
    this.starredWords = const {},
    this.memory = const {},
    this.plusUntil,
    this.nextHeartAt,
    this.pointsDay,
    this.lastStreakDay,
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

  /// Units skipped by passing their test (placement test).
  final Set<int> passedUnits;
  final Set<int> learnedWords;
  final Set<int> starredWords;

  /// Word id -> how well it is known.
  final Map<int, WordMemory> memory;

  /// When EngliSom Plus ends. Null = free user.
  final DateTime? plusUntil;

  /// The day (yyyy-mm-dd) that [todayPoints] and the last of [weekPoints]
  /// belong to. Null when not known yet.
  final String? pointsDay;

  /// The last day (yyyy-mm-dd) the server counted for the streak.
  final String? lastStreakDay;

  /// The same progress on the day of [now]: after midnight, today's points
  /// start again from 0 and the week moves on. The app may stay offline
  /// for days, so this cannot wait for the server.
  UserProgress onDay(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final key = _dayKey(today);
    if (pointsDay == key) return this;
    final last = pointsDay == null ? null : DateTime.tryParse(pointsDay!);
    if (last == null) return copyWith(pointsDay: key);
    final days = (today.difference(last).inHours + 12) ~/ 24;
    if (days <= 0) return this; // The clock went back: keep what we have.
    final moved = days.clamp(0, weekPoints.length);
    // Like the server: more missed days than streak freezes ends the streak.
    final lastStreak = lastStreakDay == null
        ? null
        : DateTime.tryParse(lastStreakDay!);
    final missed = lastStreak == null
        ? 0
        : (today.difference(lastStreak).inHours + 12) ~/ 24 - 1;
    return copyWith(
      streak: missed > streakFreezes ? 0 : streak,
      todayPoints: 0,
      weekPoints: [
        ...weekPoints.skip(moved),
        for (var i = 0; i < moved; i++) 0,
      ],
      pointsDay: key,
    );
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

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
    'passed_units': passedUnits.toList(),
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
    'points_day': pointsDay,
    'last_streak_day': lastStreakDay,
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
      passedUnits: ids(j['passed_units']),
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
      pointsDay: j['points_day'] as String?,
      lastStreakDay: j['last_streak_day'] as String?,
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
    Set<int>? passedUnits,
    Set<int>? learnedWords,
    Set<int>? starredWords,
    Map<int, WordMemory>? memory,
    DateTime? plusUntil,
    DateTime? Function()? nextHeartAt,
    String? pointsDay,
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
    passedUnits: passedUnits ?? this.passedUnits,
    learnedWords: learnedWords ?? this.learnedWords,
    starredWords: starredWords ?? this.starredWords,
    memory: memory ?? this.memory,
    plusUntil: plusUntil ?? this.plusUntil,
    nextHeartAt: nextHeartAt != null ? nextHeartAt() : this.nextHeartAt,
    pointsDay: pointsDay ?? this.pointsDay,
    lastStreakDay: lastStreakDay,
  );
}

/// Works out which lessons are done, which one is next, and which are locked.
/// Lessons unlock in order across all units.
/// Without Plus, Plus-only lessons are skipped: they stay locked but do not
/// block the free lessons after them.
Map<int, LessonState> lessonStates(
  Level level,
  UserProgress p, [
  DateTime? now,
]) {
  final plus = p.isPlusAt(now ?? DateTime.now());
  final result = <int, LessonState>{};
  var currentGiven = false;
  for (final unit in level.units) {
    final skipped = p.passedUnits.contains(unit.id);
    for (final lesson in unit.lessons) {
      if (p.completed.containsKey(lesson.id)) {
        result[lesson.id] = LessonState.done;
      } else if (lesson.isPremium && !plus) {
        // Plus-only stays locked, even in a unit passed by a test.
        result[lesson.id] = LessonState.locked;
      } else if (skipped) {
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
    1: WordMemory(strength: 6, dueAt: DateTime(2026, 1, 1)),
    2: WordMemory(strength: 1, dueAt: DateTime(2026, 1, 1)),
    3: WordMemory(strength: 4, dueAt: DateTime(2026, 1, 1)),
    4: WordMemory(strength: 7, dueAt: DateTime(2099, 1, 1)),
    5: WordMemory(strength: 7, dueAt: DateTime(2099, 1, 1)),
  },
);

/// One full answer of the server: GET /me, /progress and /stats/weekly.
typedef ServerProgress = ({
  Map<String, dynamic> user,
  Map<String, dynamic> progress,
  Map<String, dynamic> week,
});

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
      state = UserProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>)
          .onDay(DateTime.now());
    }
  }

  /// The server's copy wins (it checks and counts the points).
  void applyServer(Map<String, dynamic> user) =>
      state = UserProgress.fromJson(user);

  void _call(String method, String path, Map<String, dynamic> body) =>
      ref.read(syncProvider.notifier).recordCall(method, path, body);

  /// Hearts lost in the lesson being played now. The server only hears about
  /// them when the lesson ends, so its number is still too high.
  int _heartsNotSent = 0;

  int _minusUnsent(int hearts) =>
      hearts > _heartsNotSent ? hearts - _heartsNotSent : 0;

  /// Updates the stats from the server's "user" object.
  void applyUser(Map<String, dynamic> u) {
    DateTime? date(Object? v) => v is String ? DateTime.tryParse(v) : null;
    final avatar = u['avatar'];
    final hearts = (u['hearts'] as num?)?.toInt();
    final hadPlus = state.isPlusAt(DateTime.now());
    state = UserProgress(
      name: (u['name'] as String?) ?? state.name,
      avatar: avatar is num
          ? avatar.toInt()
          : int.tryParse('${avatar ?? ''}') ?? state.avatar,
      joinedAt: date(u['created_at']) ?? state.joinedAt,
      points: (u['points'] as num?)?.toInt() ?? state.points,
      streak: (u['streak_days'] as num?)?.toInt() ?? state.streak,
      hearts: hearts == null ? state.hearts : _minusUnsent(hearts),
      maxHearts: (u['hearts_max'] as num?)?.toInt() ?? state.maxHearts,
      nextHeartAt:
          date(u['next_heart_at']) ??
          (_heartsNotSent > 0 ? state.nextHeartAt : null),
      dailyGoal: (u['daily_goal'] as num?)?.toInt() ?? state.dailyGoal,
      streakFreezes:
          (u['streak_freezes'] as num?)?.toInt() ?? state.streakFreezes,
      plusUntil: u['has_plus'] == false ? null : date(u['plus_expires_at']),
      todayPoints: state.todayPoints,
      weekPoints: state.weekPoints,
      pointsDay: state.pointsDay,
      lastStreakDay: u.containsKey('last_streak_date')
          ? u['last_streak_date'] as String?
          : state.lastStreakDay,
      completed: state.completed,
      passedUnits: state.passedUnits,
      learnedWords: state.learnedWords,
      starredWords: state.starredWords,
      memory: state.memory,
    );
    // Plus started or ended: load the lessons again, so Plus-only lessons
    // appear (or go) now, not only after a restart.
    if (hadPlus != state.isPlusAt(DateTime.now()) &&
        ref.read(apiClientProvider) != null) {
      ref.invalidate(levelProvider);
    }
  }

  /// Updates lessons and words from GET /progress.
  void applyProgress(Map<String, dynamic> p) {
    final completed = <int, double>{};
    for (final l in (p['lessons'] as List? ?? const [])) {
      final m = l as Map<String, dynamic>;
      if (m['status'] != 'completed') continue;
      completed[(m['lesson_id'] as num).toInt()] =
          ((m['best_score'] as num?) ?? 0) / 100;
    }
    final memory = <int, WordMemory>{};
    final starred = <int>{};
    for (final w in (p['words'] as List? ?? const [])) {
      final m = w as Map<String, dynamic>;
      final id = (m['item_id'] as num).toInt();
      memory[id] = WordMemory(
        strength: ((m['box'] as num?) ?? 0).toInt(),
        dueAt: DateTime.tryParse('${m['due_at']}') ?? DateTime.now(),
      );
      if (m['is_favorite'] == true) starred.add(id);
    }
    final passed = {
      for (final u in (p['units'] as List? ?? const []))
        if ((u as Map)['test_passed_at'] != null) (u['unit_id'] as num).toInt(),
    };
    state = state.copyWith(
      completed: completed,
      // Keep units passed on this phone that the server has not seen yet.
      passedUnits: {...state.passedUnits, ...passed},
      memory: memory,
      learnedWords: memory.keys.toSet(),
      starredWords: starred,
    );
  }

  /// Updates this week's points from GET /stats/weekly.
  void applyWeekly(Map<String, dynamic> w) {
    final days = [
      for (final d in (w['days'] as List? ?? const []))
        ((d as Map)['points'] as num? ?? 0).toInt(),
    ];
    if (days.isEmpty) return;
    // The server's last day is today (in the learner's time zone).
    state = state.copyWith(
      weekPoints: days,
      todayPoints: days.last,
      pointsDay: UserProgress._dayKey(DateTime.now()),
    );
  }

  /// Gets the learner's stats, progress and week from the server.
  /// Nothing changes on the screen before [applyFetched].
  Future<ServerProgress?> fetchFromServer() async {
    final api = ref.read(apiClientProvider);
    if (api == null) return null;
    return (
      user: _user(await api.get('/me')),
      progress: await api.get('/progress'),
      week: await api.get('/stats/weekly'),
    );
  }

  void applyFetched(ServerProgress s) {
    applyUser(s.user);
    applyProgress(s.progress);
    applyWeekly(s.week);
  }

  Map<String, dynamic> _user(Map<String, dynamic> r) =>
      (r['user'] as Map<String, dynamic>?) ?? r;

  bool get _plus => state.isPlusAt(DateTime.now());

  Duration get _heartWait =>
      Duration(minutes: ref.read(settingsProvider).heartRefillMinutes);

  /// A wrong answer costs 1 heart (Plus has unlimited hearts).
  void loseHeart() {
    if (_plus || state.hearts == 0) return;
    _heartsNotSent++;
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
    // Nothing came back: keep the same state (no rebuild every minute).
    if (hearts == state.hearts && next == state.nextHeartAt) return;
    state = state.copyWith(hearts: hearts, nextHeartAt: () => next);
  }

  void _addHeart() {
    final full = state.hearts + 1 >= state.maxHearts;
    state = state.copyWith(
      hearts: full ? state.maxHearts : state.hearts + 1,
      nextHeartAt: full ? () => null : null,
    );
  }

  /// Fills all hearts with points. Returns an error message, or null.
  Future<String?> buyHeartRefill() async {
    if (state.hearts >= state.maxHearts || state.isPlusAt(DateTime.now())) {
      return So.heartsFull;
    }
    final price = ref.read(settingsProvider).heartRefillPrice;
    if (state.points < price) return So.notEnoughPoints;
    final remote = await _buy('hearts_refill');
    if (remote != _local) return remote;
    state = state.copyWith(
      points: state.points - price,
      hearts: state.maxHearts,
      nextHeartAt: () => null,
    );
    return null;
  }

  /// Buys a streak freeze with points. Returns an error message, or null.
  Future<String?> buyStreakFreeze() async {
    final price = ref.read(settingsProvider).streakFreezePrice;
    if (state.points < price) return So.notEnoughPoints;
    final remote = await _buy('streak_freeze');
    if (remote != _local) return remote;
    state = state.copyWith(
      points: state.points - price,
      streakFreezes: state.streakFreezes + 1,
    );
    return null;
  }

  static const _local = '_local';

  /// Buys on the server (it checks the points). Returns null on success,
  /// a message on failure, or [_local] when there is no server.
  ///
  /// A second tap waits for the first request instead of buying again. When
  /// the answer was lost on a slow network, the next try uses the same
  /// purchase id, so the server does not take the points twice.
  Future<String?> _buy(String key) =>
      _buying[key] ??= _buyOnce(key).whenComplete(() {
        _buying.remove(key);
      });

  final _buying = <String, Future<String?>>{};
  final _purchaseIds = <String, String>{};

  Future<String?> _buyOnce(String key) async {
    final api = ref.read(apiClientProvider);
    if (api == null) return _local;
    // The server must know the latest points and hearts first.
    final sync = ref.read(syncProvider.notifier);
    if (ref.read(syncProvider).pending > 0) await sync.sync();
    final id = _purchaseIds[key] ??= newClientId();
    try {
      final r = await api.post('/shop/$key/buy', {'purchase_id': id});
      _purchaseIds.remove(key);
      applyUser(_user(r));
      return null;
    } catch (e) {
      if (isServerRefusal(e)) _purchaseIds.remove(key);
      return switch (serverErrorKey(e)) {
        'not_enough_points' => So.notEnoughPoints,
        'hearts_full' => So.heartsFull,
        'max_freezes' => So.maxFreezes,
        _ when gotAnswer(e) => So.errorTitle,
        _ => So.needInternet,
      };
    }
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
    if (lessonId >= 0) _heartsNotSent = 0;
    ref
        .read(syncProvider.notifier)
        .recordAttempt(
          kind: lessonId < 0 ? 'review' : 'lesson',
          lessonId: lessonId < 0 ? null : lessonId,
          answers: answers,
        );
    final best = state.completed[lessonId] ?? 0;
    final goal = _earn(points);
    state = state.copyWith(
      completed: lessonId < 0
          ? null
          : {...state.completed, lessonId: accuracy > best ? accuracy : best},
      learnedWords: {...state.learnedWords, ...wordIds},
    );
    // A review of 3 or more due words gives back 1 heart, at most 5 times a
    // day (server rule). Without the limit the phone would show hearts the
    // server does not give, and offline lessons played with them would earn
    // nothing on the server.
    if (lessonId < 0 && wordIds.length >= 3 && _takeReviewHeart()) {
      _addHeart();
    }
    return goal;
  }

  /// Practice gives back at most this many hearts a day.
  static const reviewHeartsPerDay = 5;
  static const reviewHeartsKey = 'review_hearts';
  String? _reviewHeartsMemory;

  /// True (and counted) when practice may still give a heart today.
  bool _takeReviewHeart([DateTime? at]) {
    final now = at ?? DateTime.now();
    final day =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final sp = ref.read(sharedPrefsProvider);
    final saved = (sp?.getString(reviewHeartsKey) ?? _reviewHeartsMemory)
        ?.split(':');
    final given = saved != null && saved.length == 2 && saved[0] == day
        ? int.tryParse(saved[1]) ?? 0
        : 0;
    if (given >= reviewHeartsPerDay) return false;
    final value = '$day:${given + 1}';
    _reviewHeartsMemory = value;
    sp?.setString(reviewHeartsKey, value);
    return true;
  }

  /// Lessons retried today that earned points. The server pays only the
  /// first retry of a lesson each day; later ones earn nothing.
  static const retriedKey = 'retried_today';
  String? _retriedMemory;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Set<int> _retried(DateTime now) {
    final raw =
        ref.read(sharedPrefsProvider)?.getString(retriedKey) ?? _retriedMemory;
    final parts = raw?.split(':');
    if (parts == null || parts.length != 2 || parts[0] != _day(now)) {
      return {};
    }
    return {
      for (final x in parts[1].split(','))
        if (int.tryParse(x) != null) int.parse(x),
    };
  }

  /// True when [lessonId] was already retried for points today.
  bool retriedToday(int lessonId, [DateTime? at]) =>
      _retried(at ?? DateTime.now()).contains(lessonId);

  /// Remembers that [lessonId] was retried for points today.
  void markRetried(int lessonId, [DateTime? at]) {
    final now = at ?? DateTime.now();
    final value = '${_day(now)}:${({..._retried(now), lessonId}).join(',')}';
    _retriedMemory = value;
    ref.read(sharedPrefsProvider)?.setString(retriedKey, value);
  }

  /// Adds points to the total, today and this week, and counts the day for
  /// the streak. True when the daily goal is reached by these points.
  bool _earn(int points) {
    newDay();
    final wasReached = state.dailyGoalReached;
    final firstToday = state.todayPoints == 0;
    final week = [...state.weekPoints];
    if (week.isNotEmpty) week[week.length - 1] += points;
    state = state.copyWith(
      points: state.points + points,
      todayPoints: state.todayPoints + points,
      weekPoints: week,
      // With a server, only the server adds a streak day: a lesson done
      // offline and sent on a later day does not count for the streak.
      // So the phone never shows a day the server may not give.
      streak: firstToday && ref.read(apiClientProvider) == null
          ? state.streak + 1
          : state.streak,
    );
    return !wasReached && state.dailyGoalReached;
  }

  /// After midnight: today's points start again from 0 (also offline).
  void newDay([DateTime? now]) {
    final next = state.onDay(now ?? DateTime.now());
    if (!identical(next, state)) state = next;
  }

  /// The learner quit a lesson (or ran out of hearts). The server still
  /// takes the hearts for wrong answers, but gives no points or progress.
  void quitLesson({
    required int lessonId,
    required List<Map<String, dynamic>> answers,
  }) {
    if (lessonId < 0 || answers.isEmpty) return;
    _heartsNotSent = 0;
    ref
        .read(syncProvider.notifier)
        .recordAttempt(
          kind: 'lesson',
          lessonId: lessonId,
          answers: answers,
          abandoned: true,
        );
  }

  /// The learner passed a unit's test: its lessons count as done.
  /// The server checks the answers again and gives the points; [points] is
  /// what the app shows until then. True when the daily goal is reached.
  bool passUnitTest({
    required int unitId,
    required List<Map<String, dynamic>> answers,
    int points = 0,
  }) {
    recordUnitTest(unitId: unitId, answers: answers);
    state = state.copyWith(passedUnits: {...state.passedUnits, unitId});
    return points > 0 && _earn(points);
  }

  /// Saves a finished unit test (passed or not) for the server.
  void recordUnitTest({
    required int unitId,
    required List<Map<String, dynamic>> answers,
  }) {
    ref
        .read(syncProvider.notifier)
        .recordAttempt(kind: 'unit_test', unitId: unitId, answers: answers);
  }

  void toggleStar(int wordId) {
    final s = {...state.starredWords};
    final starred = !s.contains(wordId);
    starred ? s.add(wordId) : s.remove(wordId);
    state = state.copyWith(starredWords: s);
    _call('PUT', '/items/$wordId/favorite', {'favorite': starred});
  }

  /// [send] false: only on this phone (onboarding, before sign-in; a new
  /// account sends it after sign-in, an existing one keeps its own goal).
  void setDailyGoal(int points, {bool send = true}) {
    state = state.copyWith(dailyGoal: points);
    if (send) _call('PATCH', '/me', {'daily_goal': points});
  }

  void setAvatar(int avatar) {
    state = state.copyWith(avatar: avatar);
    _call('PATCH', '/me', {'avatar': avatar});
  }

  /// The server needs a name of at least this many letters.
  static const minNameLength = 2;

  void setName(String name) {
    final n = name.trim();
    if (n.length < minNameLength) return;
    state = state.copyWith(name: n);
    _call('PATCH', '/me', {'name': n});
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, UserProgress>(
  ProgressNotifier.new,
);
