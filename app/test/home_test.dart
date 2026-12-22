import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('lessonStates', () {
    test('first lesson is current for a new learner', () {
      final s = lessonStates(mockLevel, const UserProgress());
      expect(s[101], LessonState.current);
      expect(s[102], LessonState.locked);
    });

    test('next lesson after the done ones is current', () {
      final s = lessonStates(
        mockLevel,
        const UserProgress(completed: {101: 1, 102: 1}),
      );
      expect(s[101], LessonState.done);
      expect(s[201], LessonState.current);
      expect(s[202], LessonState.locked);
    });
  });

  test('a Plus lesson does not block free lessons after it', () {
    final level = Level(
      id: 1,
      code: 'A1',
      title: 'A1',
      units: [
        Unit(
          id: 1,
          number: 1,
          title: 'U',
          lessons: [
            const Lesson(id: 1, unitId: 1, title: 'a', items: []),
            const Lesson(
              id: 2,
              unitId: 1,
              title: 'b',
              items: [],
              isPremium: true,
            ),
            const Lesson(id: 3, unitId: 1, title: 'c', items: []),
          ],
        ),
      ],
    );
    final free = lessonStates(level, const UserProgress(completed: {1: 1}));
    expect(free[2], LessonState.locked);
    expect(free[3], LessonState.current);

    final now = DateTime.now();
    final plus = lessonStates(
      level,
      UserProgress(
        completed: const {1: 1},
        plusUntil: now.add(const Duration(days: 30)),
      ),
      now,
    );
    expect(plus[2], LessonState.current);
    expect(plus[3], LessonState.locked);
  });

  test('word memory uses the same gaps as the server', () {
    final now = DateTime(2026, 1, 1);
    var m = WordMemory(strength: 0, dueAt: now).answered(true, now);
    expect(m.strength, 1);
    m = WordMemory(strength: 1, dueAt: now).answered(true, now);
    expect(m.dueAt, now.add(const Duration(days: 3)));
    m = WordMemory(strength: 6, dueAt: now).answered(false, now);
    expect(m.strength, 3);
    m = WordMemory(strength: 1, dueAt: now).answered(false, now);
    expect(m.strength, 1);
  });

  test('Plus days left', () {
    final now = DateTime(2026, 1, 1, 12);
    final p = UserProgress(plusUntil: now.add(const Duration(days: 10)));
    expect(p.isPlusAt(now), isTrue);
    expect(p.plusDaysLeft(now), 10);
    expect(const UserProgress().plusDaysLeft(now), 0);
  });

  testWidgets('home shows stats, units and the BILOW bubble', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('380'), findsOneWidget);
    expect(find.text('Qoyska iyo saaxiibada'), findsOneWidget);
    expect(find.text(So.start.toUpperCase()), findsOneWidget);
  });

  testWidgets('tapping the current lesson opens its sheet', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(So.start.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text('Qoyska'), findsOneWidget);
    expect(find.text('5 ${So.words}'), findsOneWidget);
  });

  testWidgets('starting a lesson shows the word card then a question', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(So.start.toUpperCase()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(So.start.toUpperCase()).last);
    await tester.pumpAndSettle();

    expect(find.text('Mother'), findsOneWidget);
    await tester.tap(find.text(So.next.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text(So.pickPicture), findsOneWidget);
  });
}
