import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Future<ProviderContainer> _open(WidgetTester tester, String tab) async {
  final container = homeContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const EngliSomApp()),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(tab));
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('spaced repetition', () {
    final now = DateTime(2026, 12, 20);

    test('right answers make a word stronger and wait longer', () {
      var m = WordMemory(strength: 0, dueAt: now);
      m = m.answered(true, now);
      expect(m.strength, 1);
      expect(m.dueAt, now.add(const Duration(days: 1)));
      // Wrong: half the strength, but never below 1 (the server's rule).
      m = m.answered(false, now);
      expect(m.strength, 1);
    });

    test('review set holds only due words, weakest first', () {
      final p = UserProgress(
        learnedWords: const {1, 2, 3},
        memory: {
          1: WordMemory(strength: 3, dueAt: now),
          2: WordMemory(strength: 1, dueAt: now),
          3: WordMemory(strength: 2, dueAt: now.add(const Duration(days: 5))),
        },
      );
      final lesson = buildReviewLesson(mockLevel, p, now);
      expect(lesson.items.map((w) => w.id), [2, 1]);
    });
  });

  testWidgets('words tab filters starred words', (tester) async {
    await _open(tester, So.tabWords);
    expect(find.text('Hello'), findsOneWidget);

    await tester.tap(find.textContaining(So.starred));
    await tester.pumpAndSettle();
    expect(find.text('Hello'), findsNothing);
    expect(find.text('Thank you'), findsOneWidget);
  });

  testWidgets('shop buys a streak freeze with points', (tester) async {
    final c = await _open(tester, So.tabShop);
    final before = c.read(progressProvider).points;

    await tester.tap(find.text('200'));
    await tester.pumpAndSettle();

    expect(c.read(progressProvider).streakFreezes, 1);
    expect(c.read(progressProvider).points, before - 200);
  });

  testWidgets('profile shows stats and opens settings', (tester) async {
    await _open(tester, So.tabProfile);
    expect(find.text('Amina Xasan'), findsOneWidget);

    await tester.tap(find.byTooltip(So.settings));
    await tester.pumpAndSettle();
    expect(find.text(So.darkMode.toUpperCase()), findsOneWidget);
  });

  testWidgets('logout warns when progress is not synced', (tester) async {
    final c = await _open(tester, So.tabProfile);
    c.read(progressProvider.notifier).toggleStar(1);
    await tester.tap(find.byTooltip(So.settings));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text(So.logout.toUpperCase()), 200);
    await tester.tap(find.text(So.logout.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text(So.logoutUnsynced), findsOneWidget);
  });
}
