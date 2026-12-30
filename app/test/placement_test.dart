import 'dart:math';

import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/placement/placement.dart';
import 'package:englisom/features/placement/placement_screen.dart';
import 'package:englisom/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final units = PlacementTest.testable(mockLevel, plus: true);

  test('a unit with no words (only admin questions) ends the list', () {
    const quiz = QuizQuestion(
      id: 1,
      type: 'multiple_choice',
      toSomali: true,
      prompt: 'Hello',
      answers: ['Salaan'],
      options: ['Salaan', 'Biyo'],
    );
    final first = mockLevel.units.first;
    final noWords = Unit(
      id: 999,
      number: 2,
      title: 'Questions only',
      lessons: const [
        Lesson(id: 999, unitId: 999, title: 'Q', items: [], questions: [quiz]),
      ],
    );
    final level = mockLevel.withUnits([first, noWords]);
    final list = PlacementTest.testable(level, plus: true);
    expect(list.map((u) => u.id), [first.id]);
    // Passing unit 1 ends the test, it does not get stuck on unit 2.
    final t = PlacementTest(list, random: Random(1));
    while (!t.isOver) {
      t.answer(t.current!.answer);
    }
    expect(t.passed.keys, [first.id]);
  });

  test('all right: passes every unit, in order', () {
    final t = PlacementTest(units, random: Random(1));
    while (!t.isOver) {
      t.answer(t.current!.answer);
    }
    expect(t.passed.keys, units.map((u) => u.id));
    expect(t.progress, 1);
  });

  test('2 wrong in the first unit ends the test at once', () {
    final t = PlacementTest(units, random: Random(2));
    t.answer('wrong');
    expect(t.isOver, isFalse);
    t.answer('wrong');
    expect(t.isOver, isTrue);
    expect(t.passed, isEmpty);
  });

  test('pass unit 1, fail unit 2: unit 1 is skipped', () {
    final t = PlacementTest(units, random: Random(3));
    final first = t.unit!.id;
    while (t.unit!.id == first) {
      t.answer(t.current!.answer);
    }
    t.answer('x');
    t.answer('x');
    expect(t.isOver, isTrue);
    expect(t.passed.keys, [first]);
    // Its answers go to the server as a unit test.
    expect(t.passed[first]!.every((a) => a['correct'] == true), isTrue);
  });

  test('options have the answer and no repeats', () {
    final t = PlacementTest(units, random: Random(4));
    final q = t.current!;
    expect(q.options, contains(q.answer));
    expect(q.options.toSet(), hasLength(q.options.length));
  });

  test('passed units count as done on the path', () {
    final u1 = mockLevel.units.first;
    final s = lessonStates(mockLevel, UserProgress(passedUnits: {u1.id}));
    for (final l in u1.lessons) {
      expect(s[l.id], LessonState.done);
    }
    expect(s[mockLevel.units[1].lessons.first.id], LessonState.current);
  });

  testWidgets('placement screen: start, answer, see the result', (
    tester,
  ) async {
    final container = homeContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const EngliSomApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).push('/placement');
    await tester.pumpAndSettle();
    expect(find.byType(PlacementScreen), findsOneWidget);

    await tester.tap(find.text(So.placementStart.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text(So.placementMeaning), findsOneWidget);

    // Two wrong answers end the test in unit 1.
    for (var i = 0; i < 2; i++) {
      final state = tester.state(find.byType(PlacementScreen));
      final t = (state as dynamic).test as PlacementTest?;
      final wrong = t!.current!.options.firstWhere(
        (o) => o != t.current!.answer,
      );
      await tester.tap(find.text(wrong));
      await tester.pumpAndSettle();
    }
    expect(find.text(So.placementFromStart), findsOneWidget);
  });
}
