import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content_repository.dart';
import '../../data/mistakes.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/quests.dart';
import '../../data/sync.dart';
import '../../core/l10n/so.dart';
import '../../data/settings.dart';
import 'engine.dart';

enum AnswerResult { none, correct, wrong }

/// Everything about the lesson being played right now.
class LessonRun {
  const LessonRun({
    required this.lesson,
    required this.queue,
    required this.startedAt,
    required this.retry,
    this.practice = false,
    this.index = 0,
    this.result = AnswerResult.none,
    this.correct = 0,
    this.wrong = 0,
    this.combo = 0,
    this.points = 0,
    this.gained = 0,
    this.skipListening = false,
    this.finished = false,
    this.lastTypo = false,
  });

  final Lesson lesson;
  final List<Exercise> queue;
  final DateTime startedAt;

  /// The learner already finished this lesson before (fewer points).
  final bool retry;

  /// Free practice (your mistakes): no hearts, no points, not sent to
  /// the server.
  final bool practice;
  final int index;
  final AnswerResult result;
  final int correct;
  final int wrong;
  final int combo;

  /// Points for the answers so far. The points for finishing come on top.
  final int points;

  /// Points for the last answer.
  final int gained;
  final bool skipListening;
  final bool finished;

  /// The last typed answer was accepted with a small typo.
  final bool lastTypo;

  Exercise get current => queue[index];
  double get progress => queue.isEmpty ? 1 : index / queue.length;
  bool get perfect => wrong == 0;

  /// Questions answered right the first time, out of all questions.
  double get accuracy {
    final total = correct + wrong;
    return total == 0 ? 1 : correct / total;
  }

  LessonRun copyWith({
    List<Exercise>? queue,
    int? index,
    AnswerResult? result,
    int? correct,
    int? wrong,
    int? combo,
    int? points,
    int? gained,
    bool? skipListening,
    bool? finished,
    bool? lastTypo,
  }) => LessonRun(
    lesson: lesson,
    startedAt: startedAt,
    retry: retry,
    practice: practice,
    queue: queue ?? this.queue,
    index: index ?? this.index,
    result: result ?? this.result,
    correct: correct ?? this.correct,
    wrong: wrong ?? this.wrong,
    combo: combo ?? this.combo,
    points: points ?? this.points,
    gained: gained ?? this.gained,
    skipListening: skipListening ?? this.skipListening,
    finished: finished ?? this.finished,
    lastTypo: lastTypo ?? this.lastTypo,
  );
}

/// Final numbers shown on the lesson end screen.
class LessonSummary {
  const LessonSummary({
    required this.points,
    required this.accuracy,
    required this.duration,
    required this.wordsLearned,
    required this.perfect,
    required this.dailyGoalReached,
    this.testPassed,
  });

  final int points;
  final double accuracy;
  final Duration duration;
  final int wordsLearned;
  final bool perfect;
  final bool dailyGoalReached;

  /// Only for a unit test: passed or not.
  final bool? testPassed;
}

/// Id used for the daily review set.
const reviewLessonId = -1;

/// Id used for the try-before-sign-in lesson.
const trialLessonId = -2;

/// Id used for "practice your mistakes".
const mistakesLessonId = -3;

/// The id of a unit's test, so it can be opened like a lesson.
int unitTestLessonId(int unitId) => -1000 - unitId;

/// The unit of a test's lesson id, or null when it is not a unit test.
int? unitOfTest(int lessonId) => lessonId <= -1000 ? -1000 - lessonId : null;

/// Most words in one review set.
const reviewSize = 8;

/// Lessons made by the app (review, mistakes, trial), not by the admin.
bool isMadeLesson(int lessonId) => lessonId < 0;

/// A lesson made of the learned words that are due for review.
Lesson buildReviewLesson(Level level, UserProgress p, DateTime now) {
  final byId = _wordsById(level);
  final ids = p.dueWords(now).where(byId.containsKey).take(reviewSize);
  return Lesson(
    id: reviewLessonId,
    unitId: level.units.firstOrNull?.id ?? 0,
    title: 'Dib u eeg',
    items: [for (final id in ids) byId[id]!],
  );
}

/// How many learned words are due now. Words that were removed from the
/// course are not counted, because they cannot be practised.
int dueWordCount(Level level, UserProgress p, DateTime now) {
  final byId = _wordsById(level);
  return p.dueWords(now).where(byId.containsKey).length;
}

/// A lesson made of the words the learner got wrong, most mistakes first.
Lesson buildMistakesLesson(Level level, Map<int, int> mistakes) {
  final byId = _wordsById(level);
  final ids = MistakesNotifier.ordered(mistakes)
      .where(byId.containsKey)
      .take(reviewSize);
  return Lesson(
    id: mistakesLessonId,
    unitId: level.units.firstOrNull?.id ?? 0,
    title: 'Khaladaadkaaga',
    items: [for (final id in ids) byId[id]!],
  );
}

Map<int, WordItem> _wordsById(Level level) => {
  for (final u in level.units)
    for (final l in u.lessons)
      for (final w in l.items) w.id: w,
};

/// Other words from the same units, so a short review still has
/// 4 answers to pick from.
List<WordItem> _neighbourWords(Level level, Lesson lesson) {
  final ids = {for (final w in lesson.items) w.id};
  return [
    for (final u in level.units)
      if (u.lessons.any((l) => l.items.any((w) => ids.contains(w.id))))
        for (final l in u.lessons)
          for (final w in l.items)
            if (!ids.contains(w.id)) w,
  ];
}

/// The unit test as a lesson: only the admin's questions.
Lesson buildUnitTest(Unit unit) => Lesson(
  id: unitTestLessonId(unit.id),
  unitId: unit.id,
  title: So.unitTest,
  items: const [],
  questions: unit.test,
);

Unit? findUnit(Level level, int? id) =>
    level.units.where((u) => u.id == id).firstOrNull;

Lesson? findLesson(Level level, int id) {
  for (final u in level.units) {
    for (final l in u.lessons) {
      if (l.id == id) return l;
    }
  }
  return null;
}

class LessonController extends Notifier<LessonRun> {
  LessonController(this.lessonId);
  final int lessonId;

  /// Every answer, sent to the server so it can check the points.
  final _answers = <Map<String, dynamic>>[];

  /// Words and questions answered right. Each one gives points once.
  final _right = <Object>{};

  /// Word id -> right every time in this run. Like the server, a word moves
  /// once per lesson (up if it was always right), not once per answer.
  final _wordsRight = <int, bool>{};

  void _saveWordMemory() {
    final progress = ref.read(progressProvider.notifier);
    for (final e in _wordsRight.entries) {
      progress.recordAnswer(e.key, e.value);
    }
    _wordsRight.clear();
  }

  /// Set when this is a unit test.
  Unit? _testOf;

  /// A lesson already retried for points today: this retry earns nothing
  /// (server rule: only the first retry of the day pays).
  bool _retryPaidToday = false;

  @override
  LessonRun build() {
    final p = ref.read(progressProvider);
    final Lesson lesson;
    var extra = const <WordItem>[];
    if (lessonId == trialLessonId) {
      lesson = ref.read(trialLessonProvider).requireValue;
    } else {
      final level = ref.read(levelProvider).requireValue;
      lesson = switch (lessonId) {
        reviewLessonId => buildReviewLesson(level, p, DateTime.now()),
        mistakesLessonId => buildMistakesLesson(
          level,
          ref.read(mistakesProvider),
        ),
        _ when unitOfTest(lessonId) != null => buildUnitTest(
          _testOf = findUnit(level, unitOfTest(lessonId))!,
        ),
        _ => findLesson(level, lessonId)!,
      };
      final test = _testOf;
      if (test != null) {
        extra = [for (final l in test.lessons) ...l.items];
      }
      if (lessonId == reviewLessonId || lessonId == mistakesLessonId) {
        extra = _neighbourWords(level, lesson);
      }
    }
    final practice = lessonId == mistakesLessonId;
    final retry =
        lessonId == reviewLessonId ||
        practice ||
        p.completed.containsKey(lessonId);
    _retryPaidToday =
        lessonId >= 0 &&
        p.completed.containsKey(lessonId) &&
        ref.read(progressProvider.notifier).retriedToday(lessonId);
    return LessonRun(
      lesson: lesson,
      queue: buildExercises(lesson, review: retry, extraWords: extra),
      startedAt: DateTime.now(),
      retry: retry,
      practice: practice,
    );
  }

  /// The points for [right] different right answers, counted like the
  /// server does. A unit test and a review give no points for finishing.
  int _pointsFor(int right, LessonRun s) {
    if (s.practice || _retryPaidToday) return 0;
    final settings = ref.read(settingsProvider);
    final max = s.lesson.questionCount ?? right;
    final counted = right > max ? max : right;
    return _testOf != null
        ? settings.points.unitTest(
            correct: counted,
            multiplier: settings.pointsMultiplier,
          )
        : settings.points.total(
            correct: counted,
            retry: s.retry,
            review: s.lesson.id == reviewLessonId,
            multiplier: settings.pointsMultiplier,
          );
  }

  /// Counts a right answer; returns the points it adds.
  int _reward(Exercise ex, LessonRun s) {
    if (!_right.add(ex.pointsKey)) return 0;
    return _pointsFor(_right.length, s) - _pointsFor(_right.length - 1, s);
  }

  /// Checks an answer. Returns the result so the screen can react.
  AnswerResult answer(bool isCorrect, {bool typo = false}) {
    final s = state;
    if (s.result != AnswerResult.none) return s.result;
    final ex = s.current;
    final word = ex.wordId;
    if (word != null) {
      ref.read(mistakesProvider.notifier).record(word, isCorrect);
    }
    if (!s.practice) {
      if (word != null) {
        _wordsRight[word] = (_wordsRight[word] ?? true) && isCorrect;
      }
      _answers.add({'item_id': ?word, 'correct': isCorrect});
    }
    if (isCorrect) {
      final gained = _reward(ex, s);
      state = s.copyWith(
        result: AnswerResult.correct,
        correct: s.correct + 1,
        combo: s.combo + 1,
        points: s.points + gained,
        gained: gained,
        lastTypo: typo,
      );
    } else {
      // Wrong questions come back at the end of the lesson (not in a test).
      state = s.copyWith(
        result: AnswerResult.wrong,
        wrong: s.wrong + 1,
        combo: 0,
        queue: _testOf == null ? [...s.queue, ex] : null,
        gained: 0,
        lastTypo: false,
      );
      // Only real lessons cost hearts. Review and practice never do (the
      // server agrees): they are how a learner earns hearts back.
      if (ex.canCostHeart && !isMadeLesson(lessonId)) {
        ref.read(progressProvider.notifier).loseHeart();
      }
    }
    return state.result;
  }

  /// Word cards move on without a check.
  void markSeen() {
    state = state.copyWith(result: AnswerResult.correct);
    next();
  }

  /// A finished matching game. In a lesson it is only practice; in a unit
  /// test it is one question, with one wrong pair allowed.
  void matchingDone(int mistakes) {
    if (_testOf == null) return markSeen();
    answer(mistakes <= 1);
    next();
  }

  /// "Can't listen now": skips listening questions in this lesson.
  void skipListening() {
    final s = state;
    state = s.copyWith(
      skipListening: true,
      queue: [
        for (var i = 0; i < s.queue.length; i++)
          if (i <= s.index || s.queue[i] is! ListeningExercise) s.queue[i],
      ],
      result: AnswerResult.correct,
    );
    next();
  }

  void next() {
    final s = state;
    var i = s.index + 1;
    if (i >= s.queue.length) {
      state = s.copyWith(
        index: s.queue.length - 1,
        finished: true,
        result: AnswerResult.none,
      );
      return;
    }
    state = s.copyWith(index: i, result: AnswerResult.none, lastTypo: false);
  }

  /// The server accepts at most question_count x 2 answers per lesson.
  int _maxAnswers(LessonRun s) {
    final questions =
        s.lesson.questionCount ??
        s.queue.where((e) => e is! IntroCard && e is! MatchingExercise).length;
    return questions * 2;
  }

  /// The answers for the server, at most [_maxAnswers]. When there are more
  /// (a Plus learner with many wrong answers), the right ones go first, so
  /// the server gives the same points the phone showed.
  List<Map<String, dynamic>> _toSend(LessonRun s) {
    final max = _maxAnswers(s);
    if (_answers.length <= max) return [..._answers];
    return [
      ..._answers.where((a) => a['correct'] == true),
      ..._answers.where((a) => a['correct'] != true),
    ].take(max).toList();
  }

  /// The learner quit, or ran out of hearts. The answers so far go to the
  /// server, so the hearts lost here are lost there too.
  void abandon() {
    final s = state;
    if (s.finished || _answers.isEmpty) return;
    // Only a quit lesson is sent (not a review or a test), so only then
    // do its words move, like on the server.
    s.lesson.id >= 0 ? _saveWordMemory() : _wordsRight.clear();
    ref
        .read(progressProvider.notifier)
        .quitLesson(lessonId: s.lesson.id, answers: _toSend(s));
    _answers.clear();
    ref.read(syncProvider.notifier).sync();
  }

  /// Saves the lesson and returns the numbers for the end screen.
  LessonSummary finish() {
    final s = state;
    if (s.practice) {
      // Free practice: nothing to save or send.
      return LessonSummary(
        points: 0,
        accuracy: s.accuracy,
        duration: DateTime.now().difference(s.startedAt),
        wordsLearned: 0,
        perfect: false,
        dailyGoalReached: false,
      );
    }
    final test = _testOf;
    if (test != null) return _finishTest(s, test);
    final total = _pointsFor(_right.length, s);
    _saveWordMemory();
    if (s.lesson.id >= 0 && s.retry && total > 0) {
      ref.read(progressProvider.notifier).markRetried(s.lesson.id);
    }
    final known = ref.read(progressProvider).learnedWords;
    final newWords = s.lesson.items.where((w) => !known.contains(w.id)).length;
    final goal = ref
        .read(progressProvider.notifier)
        .finishLesson(
          lessonId: s.lesson.id,
          accuracy: s.accuracy,
          points: total,
          wordIds: s.lesson.items.map((w) => w.id),
          answers: _toSend(s),
          seconds: DateTime.now().difference(s.startedAt).inSeconds,
        );
    ref
        .read(questsProvider.notifier)
        .lessonFinished(
          isReview: s.lesson.id == reviewLessonId,
          perfect: s.perfect,
          correct: s.correct,
          newWords: s.lesson.id == reviewLessonId ? 0 : newWords,
        );
    // Send it now if there is internet; otherwise it waits on the phone.
    ref.read(syncProvider.notifier).sync();
    return LessonSummary(
      points: total,
      accuracy: s.accuracy,
      duration: DateTime.now().difference(s.startedAt),
      wordsLearned: s.retry ? 0 : s.lesson.items.length,
      perfect: s.perfect && !s.retry,
      dailyGoalReached: goal,
    );
  }

  LessonSummary _finishTest(LessonRun s, Unit unit) {
    final progress = ref.read(progressProvider.notifier);
    final first = !ref.read(progressProvider).passedUnits.contains(unit.id);
    // Nothing answered (every question was a skipped listening one).
    final answered = _answers.isNotEmpty;
    final passed = answered && (s.accuracy * 100).round() >= unit.passMark;
    if (answered) _saveWordMemory();
    // Points only for the first time it is passed (server rule).
    final points = passed && first ? _pointsFor(_right.length, s) : 0;
    var goal = false;
    if (passed) {
      goal = progress.passUnitTest(
        unitId: unit.id,
        answers: _answers,
        points: points,
      );
    } else if (answered) {
      progress.recordUnitTest(unitId: unit.id, answers: _answers);
    }
    ref.read(syncProvider.notifier).sync();
    return LessonSummary(
      points: points,
      accuracy: answered ? s.accuracy : 0,
      duration: DateTime.now().difference(s.startedAt),
      wordsLearned: 0,
      perfect: false,
      dailyGoalReached: goal,
      testPassed: passed,
    );
  }
}

final lessonControllerProvider = NotifierProvider.autoDispose
    .family<LessonController, LessonRun, int>(LessonController.new);
