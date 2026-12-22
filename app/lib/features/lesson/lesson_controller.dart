import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/content_repository.dart';
import '../../data/mistakes.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/quests.dart';
import '../../data/sync.dart';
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
  final int points;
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
    required this.perfectBonus,
    required this.dailyGoalReached,
  });

  final int points;
  final double accuracy;
  final Duration duration;
  final int wordsLearned;
  final int perfectBonus;
  final bool dailyGoalReached;
}

/// Id used for the daily review set.
const reviewLessonId = -1;

/// Id used for the try-before-sign-in lesson.
const trialLessonId = -2;

/// Id used for "practice your mistakes".
const mistakesLessonId = -3;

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
    unitId: level.units.first.id,
    title: 'Dib u eeg',
    items: [for (final id in ids) byId[id]!],
  );
}

/// A lesson made of the words the learner got wrong, most mistakes first.
Lesson buildMistakesLesson(Level level, Map<int, int> mistakes) {
  final byId = _wordsById(level);
  final ids = MistakesNotifier.ordered(mistakes)
      .where(byId.containsKey)
      .take(reviewSize);
  return Lesson(
    id: mistakesLessonId,
    unitId: level.units.first.id,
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
        _ => findLesson(level, lessonId)!,
      };
      if (lessonId == reviewLessonId || lessonId == mistakesLessonId) {
        extra = _neighbourWords(level, lesson);
      }
    }
    final practice = lessonId == mistakesLessonId;
    final retry =
        lessonId == reviewLessonId ||
        practice ||
        p.completed.containsKey(lessonId);
    return LessonRun(
      lesson: lesson,
      queue: buildExercises(lesson, review: retry, extraWords: extra),
      startedAt: DateTime.now(),
      retry: retry,
      practice: practice,
    );
  }

  /// Checks an answer. Returns the result so the screen can react.
  AnswerResult answer(bool isCorrect, {bool typo = false}) {
    final s = state;
    if (s.result != AnswerResult.none) return s.result;
    final ex = s.current;
    ref.read(mistakesProvider.notifier).record(ex.item.id, isCorrect);
    if (!s.practice) {
      ref.read(progressProvider.notifier).recordAnswer(ex.item.id, isCorrect);
      _answers.add({'item_id': ex.item.id, 'correct': isCorrect});
    }
    if (isCorrect) {
      state = s.copyWith(
        result: AnswerResult.correct,
        correct: s.correct + 1,
        combo: s.combo + 1,
        points: s.practice ? 0 : s.points + Points.forCorrect(retry: s.retry),
        lastTypo: typo,
      );
    } else {
      // Wrong questions come back at the end of the lesson.
      state = s.copyWith(
        result: AnswerResult.wrong,
        wrong: s.wrong + 1,
        combo: 0,
        queue: [...s.queue, ex],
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

  /// Intro cards and finished matching games move on without a check.
  void markSeen({bool award = false}) {
    final s = state;
    state = s.copyWith(
      result: AnswerResult.correct,
      points: award && !s.practice
          ? s.points + Points.forCorrect(retry: s.retry)
          : s.points,
    );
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

  /// The learner quit, or ran out of hearts. The answers so far go to the
  /// server, so the hearts lost here are lost there too.
  void abandon() {
    final s = state;
    if (s.finished || _answers.isEmpty) return;
    ref
        .read(progressProvider.notifier)
        .quitLesson(
          lessonId: s.lesson.id,
          answers: _answers.take(_maxAnswers(s)).toList(),
        );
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
        perfectBonus: 0,
        dailyGoalReached: false,
      );
    }
    final bonus = s.perfect && !s.retry ? Points.perfectBonus : 0;
    final total = s.points + bonus;
    final known = ref.read(progressProvider).learnedWords;
    final newWords = s.lesson.items.where((w) => !known.contains(w.id)).length;
    final goal = ref
        .read(progressProvider.notifier)
        .finishLesson(
          lessonId: s.lesson.id,
          accuracy: s.accuracy,
          points: total,
          wordIds: s.lesson.items.map((w) => w.id),
          answers: _answers.take(_maxAnswers(s)).toList(),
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
      perfectBonus: bonus,
      dailyGoalReached: goal,
    );
  }
}

final lessonControllerProvider = NotifierProvider.autoDispose
    .family<LessonController, LessonRun, int>(LessonController.new);
