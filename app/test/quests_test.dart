import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/quests.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  test('each day has 3 different quests, and they change by day', () {
    final a = questsFor('2026-12-21');
    final b = questsFor('2026-12-22');
    expect(a, hasLength(3));
    expect(a.map((q) => q.kind).toSet(), hasLength(3));
    expect(a.map((q) => q.kind), isNot(b.map((q) => q.kind)));
  });

  test('finished lessons fill the quests; a new day starts from zero', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final n = container.read(questsProvider.notifier);
    var now = DateTime(2026, 12, 21, 9);
    n.now = () => now;
    n.refresh();

    n.lessonFinished(isReview: false, perfect: true, correct: 8, newWords: 5);
    n.lessonFinished(isReview: true, perfect: true, correct: 7, newWords: 0);
    final d = container.read(questsProvider);
    expect(d.count(QuestKind.lessons), 1);
    expect(d.count(QuestKind.review), 1);
    expect(d.count(QuestKind.perfect), 1);
    expect(d.count(QuestKind.correct), 15);
    expect(d.count(QuestKind.words), 5);
    // Every kind's target is reached except "2 lessons".
    for (final q in d.quests) {
      expect(d.isDone(q), q.kind != QuestKind.lessons);
    }

    now = DateTime(2026, 12, 22, 7);
    n.refresh();
    expect(container.read(questsProvider).day, '2026-12-22');
    expect(container.read(questsProvider).doneCount, 0);
  });

  testWidgets('home shows the quests bar; tapping it lists the quests', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();
    expect(find.text(So.questsTitle), findsOneWidget);
    expect(find.text('0/3'), findsOneWidget);

    await tester.tap(find.text(So.questsTitle));
    await tester.pumpAndSettle();
    final today = questsFor(dayKey(DateTime.now()));
    for (final q in today) {
      expect(find.text(q.title), findsOneWidget);
    }
  });
}
