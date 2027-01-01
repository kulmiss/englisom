import 'dart:math';

import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final lesson = mockLevel.units[1].lessons.first; // Qoyska, 5 words

  group('buildExercises', () {
    test('new lesson starts with a word card and has every type', () {
      final ex = buildExercises(lesson, random: Random(1));
      expect(ex.first, isA<IntroCard>());
      expect(ex.whereType<IntroCard>().length, lesson.items.length);
      expect(ex.whereType<ChoiceExercise>(), isNotEmpty);
      expect(ex.whereType<TypingExercise>(), isNotEmpty);
      expect(ex.whereType<ListeningExercise>(), isNotEmpty);
      expect(ex.whereType<MatchingExercise>().length, 1);
    });

    test('keeps the lesson length the admin set', () {
      final short = Lesson(
        id: lesson.id,
        unitId: lesson.unitId,
        title: lesson.title,
        items: lesson.items,
        questionCount: 4,
      );
      final ex = buildExercises(short, random: Random(1));
      expect(ex.where((e) => e is! IntroCard).length, 4);
      expect(ex.whereType<IntroCard>().length, lesson.items.length);
    });

    test('a lesson done before has no word cards', () {
      final ex = buildExercises(lesson, review: true, random: Random(1));
      expect(ex.whereType<IntroCard>(), isEmpty);
    });

    test('choice options hold the answer once and no repeats', () {
      for (final e in buildExercises(
        lesson,
        random: Random(2),
      ).whereType<ChoiceExercise>()) {
        expect(e.options.where((o) => o == e.answer).length, 1);
        expect(e.options.toSet().length, e.options.length);
      }
    });
  });

  group('typing', () {
    test('a curly apostrophe from the phone keyboard is right', () {
      expect(typingMatches('I\u2019m', "I'm"), isTrue);
      expect(typingMatches('it\u2019s', "it's"), isTrue);
      expect(typingMatches('don\u2019t', "don't"), isTrue);
    });

    test('forgives small typos in longer words', () {
      expect(typingMatches('mothr', 'Mother'), isTrue);
      expect(typingMatches('  MOTHER ', 'Mother'), isTrue);
      expect(hasTypo('mothr', 'Mother'), isTrue);
      expect(typingMatches('father', 'Mother'), isFalse);
    });

    test('short words must be exact', () {
      expect(typingMatches('yes', 'Yes'), isTrue);
      expect(typingMatches('yas', 'Yes'), isFalse);
    });

    test('ignores punctuation', () {
      expect(typingMatches('how are you', 'How are you?'), isTrue);
    });
  });

  test('combo messages at 3, 5 and 10', () {
    expect(comboMessage(3), isNotNull);
    expect(comboMessage(4), isNull);
    expect(comboMessage(10), isNotNull);
  });

  group('LessonController', () {
    late ProviderContainer container;

    setUp(() async {
      container = ProviderContainer();
      await container.read(levelProvider.future);
    });
    tearDown(() => container.dispose());

    LessonController ctrl() =>
        container.read(lessonControllerProvider(lesson.id).notifier);
    LessonRun run() => container.read(lessonControllerProvider(lesson.id));

    test('wrong answer costs a heart and repeats at the end', () {
      container.listen(lessonControllerProvider(lesson.id), (_, _) {});
      final before = run().queue.length;
      while (run().current is IntroCard) {
        ctrl().markSeen();
      }
      final heartsBefore = container.read(progressProvider).hearts;
      ctrl().answer(false);
      expect(run().queue.length, before + 1);
      expect(run().combo, 0);
      expect(container.read(progressProvider).hearts, heartsBefore - 1);
    });

    test('review costs no hearts and goes on at 0 hearts', () {
      final ids = [for (final w in lesson.items) w.id];
      container.read(progressProvider.notifier).applyServer({
        'learned_words': ids,
        'hearts': 0,
      });
      container.listen(lessonControllerProvider(reviewLessonId), (_, _) {});
      final review = container.read(
        lessonControllerProvider(reviewLessonId).notifier,
      );
      expect(
        container.read(lessonControllerProvider(reviewLessonId)).queue,
        isNotEmpty,
      );
      container.read(progressProvider.notifier).applyServer({
        'learned_words': ids,
        'hearts': 2,
      });
      review.answer(false);
      expect(container.read(progressProvider).hearts, 2);
    });

    test('perfect lesson counts points like the server and saves progress', () {
      container.listen(lessonControllerProvider(lesson.id), (_, _) {});
      while (!run().finished) {
        if (run().current is IntroCard || run().current is MatchingExercise) {
          ctrl().markSeen();
        } else {
          ctrl().answer(true);
          ctrl().next();
        }
      }
      final pointsBefore = container.read(progressProvider).points;
      final s = ctrl().finish();
      // 1 point for each word (each word once) and 10 for the lesson.
      expect(s.points, lesson.items.length + 10);
      expect(s.perfect, isTrue);
      expect(s.accuracy, 1.0);
      expect(s.wordsLearned, lesson.items.length);
      final p = container.read(progressProvider);
      expect(p.points, pointsBefore + s.points);
      expect(p.completed[lesson.id], 1.0);
    });

    test('only the first retry of a lesson each day earns points', () {
      container.read(progressProvider.notifier).state = UserProgress(
        completed: {lesson.id: 1.0},
      );
      int play() {
        final sub = container.listen(
          lessonControllerProvider(lesson.id),
          (_, _) {},
        );
        while (!run().finished) {
          final ex = run().current;
          if (ex is IntroCard || ex is MatchingExercise) {
            ctrl().markSeen();
          } else {
            ctrl().answer(true);
            ctrl().next();
          }
        }
        final points = ctrl().finish().points;
        sub.close();
        container.invalidate(lessonControllerProvider(lesson.id));
        return points;
      }

      expect(play(), greaterThan(0));
      expect(play(), 0);
    });

    test('a word moves up once per lesson, like on the server', () {
      container.read(progressProvider.notifier).state = const UserProgress();
      container.listen(lessonControllerProvider(lesson.id), (_, _) {});
      final asked = <int, int>{};
      while (!run().finished) {
        final ex = run().current;
        if (ex is IntroCard || ex is MatchingExercise) {
          ctrl().markSeen();
        } else {
          if (ex.wordId != null) {
            asked[ex.wordId!] = (asked[ex.wordId!] ?? 0) + 1;
          }
          ctrl().answer(true);
          ctrl().next();
        }
      }
      ctrl().finish();
      // Some words were asked more than once, but each moves up 1 box only.
      expect(asked.values.any((n) => n > 1), isTrue);
      final memory = container.read(progressProvider).memory;
      for (final id in asked.keys) {
        expect(memory[id]!.strength, 1, reason: 'word $id');
      }
    });
  });

  group('hearts', () {
    test('refill brings hearts back over time', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(progressProvider.notifier);
      n.loseHeart();
      n.loseHeart();
      expect(c.read(progressProvider).hearts, 3);
      n.refillHearts(DateTime.now().add(const Duration(hours: 9)));
      expect(c.read(progressProvider).hearts, 5);
      expect(c.read(progressProvider).nextHeartAt, isNull);
    });

    test('buying a refill costs points', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(progressProvider.notifier);
      n.loseHeart();
      final pts = c.read(progressProvider).points;
      expect(await n.buyHeartRefill(), isNull);
      expect(c.read(progressProvider).hearts, 5);
      expect(c.read(progressProvider).points, lessThan(pts));
    });

    test('a Plus learner cannot buy a refill (hearts are endless)', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(progressProvider.notifier);
      n.loseHeart();
      n.applyUser({
        'has_plus': true,
        'plus_expires_at': DateTime.now()
            .add(const Duration(days: 30))
            .toIso8601String(),
      });
      final pts = c.read(progressProvider).points;
      expect(await n.buyHeartRefill(), isNotNull);
      expect(c.read(progressProvider).points, pts);
    });
  });
}
