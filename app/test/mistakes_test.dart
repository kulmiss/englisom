import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/mistakes.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mistakes list', () {
    test('wrong adds, right removes', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(mistakesProvider.notifier);
      n.record(1, false);
      n.record(1, false);
      n.record(2, false);
      expect(c.read(mistakesProvider), {1: 2, 2: 1});
      n.record(1, true);
      expect(c.read(mistakesProvider)[1], 1);
      n.record(1, true);
      expect(c.read(mistakesProvider).containsKey(1), isFalse);
      n.record(3, true); // a right answer on a new word adds nothing
      expect(c.read(mistakesProvider), {2: 1});
    });

    test('count stops at the max and the list keeps its size', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final n = c.read(mistakesProvider.notifier);
      for (var i = 0; i < 5; i++) {
        n.record(1, false);
      }
      expect(c.read(mistakesProvider)[1], MistakesNotifier.maxCount);
      for (var i = 100; i < 200; i++) {
        n.record(i, false);
      }
      expect(c.read(mistakesProvider).length, MistakesNotifier.maxWords);
      expect(c.read(mistakesProvider).containsKey(1), isFalse);
    });

    test('most mistakes first, then the newest', () {
      expect(MistakesNotifier.ordered({1: 1, 2: 3, 3: 1, 4: 3}), [4, 2, 3, 1]);
    });
  });

  group('practice your mistakes', () {
    late ProviderContainer c;

    setUp(() async {
      c = ProviderContainer();
      await c.read(levelProvider.future);
      final n = c.read(mistakesProvider.notifier);
      for (final w in mockLevel.units[1].lessons.first.items.take(2)) {
        n.record(w.id, false);
      }
    });
    tearDown(() => c.dispose());

    LessonController ctrl() =>
        c.read(lessonControllerProvider(mistakesLessonId).notifier);
    LessonRun run() => c.read(lessonControllerProvider(mistakesLessonId));

    test('uses the wrong words, with 4 answers to pick from', () {
      c.listen(lessonControllerProvider(mistakesLessonId), (_, _) {});
      expect(run().practice, isTrue);
      expect(run().lesson.items.length, 2);
      expect(run().queue.whereType<IntroCard>(), isEmpty);
      for (final e in run().queue.whereType<ChoiceExercise>()) {
        expect(e.options.length, 4);
      }
    });

    test('costs no hearts and gives no points', () {
      c.listen(lessonControllerProvider(mistakesLessonId), (_, _) {});
      final before = c.read(progressProvider);
      ctrl().answer(false);
      ctrl().next();
      while (!run().finished) {
        if (run().current is MatchingExercise) {
          ctrl().markSeen(award: true);
        } else {
          ctrl().answer(true);
          ctrl().next();
        }
      }
      final s = ctrl().finish();
      final after = c.read(progressProvider);
      expect(s.points, 0);
      expect(after.hearts, before.hearts);
      expect(after.points, before.points);
      expect(after.memory, before.memory);
    });

    test('right answers clear words from the list', () {
      c.listen(lessonControllerProvider(mistakesLessonId), (_, _) {});
      while (!run().finished) {
        if (run().current is MatchingExercise) {
          ctrl().markSeen();
        } else {
          ctrl().answer(true);
          ctrl().next();
        }
      }
      expect(c.read(mistakesProvider), isEmpty);
    });
  });
}
