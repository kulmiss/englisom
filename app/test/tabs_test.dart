import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/widgets/tab_page.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:englisom/features/words/word_tile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  // An overflow or a layout error fails these tests.
  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('a small phone with big text', const Size(320, 568), 2.0),
    ('a tablet', const Size(800, 1280), 1.0),
  ]) {
    for (final (who, progress) in [
      ('a learner', sampleProgress),
      ('a new learner', const UserProgress()),
      ('a Plus learner', UserProgress(plusUntil: DateTime(2099))),
    ]) {
      testWidgets('all tabs fit $name for $who', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final c = await _open(tester, So.tabReview);
        c.read(progressProvider.notifier).state = progress;
        for (final tab in [
          So.tabReview,
          So.tabWords,
          So.tabShop,
          So.tabProfile,
        ]) {
          await tester.tap(find.bySemanticsLabel(tab).last);
          await tester.pumpAndSettle();
          expect(find.byType(HeroCard), findsOneWidget);
          // To the end of the page, so every card is laid out.
          await tester.fling(
            find.byType(CustomScrollView),
            const Offset(0, -3000),
            5000,
          );
          await tester.pumpAndSettle();
        }
      });
    }
  }

  testWidgets('review counts only words that are still in the course', (
    tester,
  ) async {
    final c = await _open(tester, So.tabReview);
    final id = mockLevel.units.first.lessons.first.items.first.id;
    // 999999 was learned, then removed from the course in the admin panel.
    c.read(progressProvider.notifier).state = UserProgress(
      learnedWords: {id, 999999},
    );
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsNothing);
  });

  testWidgets('starred count shows only words still in the course', (
    tester,
  ) async {
    final c = await _open(tester, So.tabWords);
    final id = mockLevel.units.first.lessons.first.items.first.id;
    c.read(progressProvider.notifier).state = UserProgress(
      starredWords: {id, 999999},
    );
    await tester.pumpAndSettle();
    expect(find.text('${So.starred} · 1'), findsOneWidget);
  });

  testWidgets('the name sheet saves and closes without an error', (
    tester,
  ) async {
    final c = await _open(tester, So.tabProfile);
    await tester.tap(find.text(c.read(progressProvider).name).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'Hodan Ali');
    await tester.tap(find.text(So.save.toUpperCase()).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(c.read(progressProvider).name, 'Hodan Ali');
  });

  testWidgets('tab names changed in the admin panel show up', (tester) async {
    addTearDown(() => So.custom = const {});
    final c = await _open(tester, So.tabReview);
    So.custom = const {'tabShop': 'Suuq'};
    // Any rebuild of the tab bar (here: a new tab) shows the new name.
    await tester.tap(find.bySemanticsLabel(So.tabWords).last);
    await tester.pumpAndSettle();
    expect(find.text('Suuq'), findsOneWidget);
    expect(c, isNotNull);
  });

  testWidgets('words tab builds only the rows in view', (tester) async {
    final c = await _open(tester, So.tabWords);
    final ids = {
      for (final u in mockLevel.units)
        for (final l in u.lessons)
          for (final w in l.items) w.id,
    };
    c.read(progressProvider.notifier).state = UserProgress(learnedWords: ids);
    await tester.pumpAndSettle();
    expect(find.byType(WordTile).evaluate().length, lessThan(ids.length));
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
