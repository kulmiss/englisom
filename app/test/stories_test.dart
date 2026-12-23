import 'dart:io';

import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/features/stories/story_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final stories = parseStories(
    File('assets/stories/a1.json').readAsStringSync(),
  );

  test('every story file entry is complete', () {
    expect(stories, isNotEmpty);
    expect(stories.map((s) => s.id).toSet().length, stories.length);
    for (final s in stories) {
      expect(s.lines, isNotEmpty, reason: s.title);
      expect(s.questions, isNotEmpty, reason: s.title);
      for (final l in s.lines) {
        expect(l.en.trim(), isNotEmpty);
        expect(l.so.trim(), isNotEmpty);
      }
      for (final q in s.questions) {
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
      }
    }
  });

  test('stories open in order', () {
    expect(storyIsOpen(stories, {}, 0), isTrue);
    expect(storyIsOpen(stories, {}, 1), isFalse);
    expect(storyIsOpen(stories, {stories[0].id}, 1), isTrue);
  });

  testWidgets('read a story from the Review tab to the end', (tester) async {
    final container = homeContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const EngliSomApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(So.tabReview));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining(So.stories));
    await tester.pumpAndSettle();

    final first = stories.first;
    await tester.tap(find.text(first.title));
    await tester.pumpAndSettle();
    expect(find.text(first.lines.first.en), findsOneWidget);

    for (var i = 1; i < first.lines.length; i++) {
      await tester.tap(find.text(So.continueBtn.toUpperCase()).last);
      await tester.pumpAndSettle();
    }
    expect(find.text(first.lines.last.en), findsOneWidget);

    for (final q in first.questions) {
      await tester.tap(find.text(So.continueBtn.toUpperCase()).last);
      await tester.pumpAndSettle();
      expect(find.text(q.question), findsOneWidget);
      await tester.tap(find.text(q.options[q.answer]));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text(So.continueBtn.toUpperCase()).last);
    await tester.pumpAndSettle();
    expect(find.text(So.storyDone), findsOneWidget);
    expect(container.read(storiesDoneProvider), {first.id});
  });
}
