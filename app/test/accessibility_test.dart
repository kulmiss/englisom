import 'package:englisom/app.dart';
import 'package:englisom/core/router.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// Every button needs a name for screen readers and must be big enough
// to tap easily (48 x 48).
void main() {
  for (final r in [
    '/welcome',
    '/home',
    '/review',
    '/words',
    '/shop',
    '/profile',
    '/settings',
    '/stories',
    '/daily-goal',
    '/lesson/1',
  ]) {
    testWidgets('$r buttons have names and are easy to tap', (t) async {
      final h = t.ensureSemantics();
      final c = ProviderContainer(
        overrides: [
          routerProvider.overrideWith((ref) => buildRouter(initialLocation: r)),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EngliSomApp()),
      );
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 2));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      h.dispose();
    });
  }

  testWidgets('every exercise of a lesson passes the button checks', (t) async {
    final h = t.ensureSemantics();
    final id = mockLevel.units.first.lessons.first.id;
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/lesson/$id'),
        ),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 2));
    final ctrl = c.read(lessonControllerProvider(id).notifier);
    final seen = <Type>{};
    for (var n = 0; n < 200; n++) {
      final s = c.read(lessonControllerProvider(id));
      if (s.finished || s.queue.isEmpty) break;
      if (seen.add(s.current.runtimeType)) {
        await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(t, meetsGuideline(androidTapTargetGuideline));
      }
      switch (s.current) {
        case IntroCard():
          ctrl.markSeen();
        case MatchingExercise():
          ctrl.matchingDone(0);
        default:
          ctrl.answer(true);
          await t.pump(const Duration(milliseconds: 600));
          ctrl.next();
      }
      await t.pump(const Duration(milliseconds: 600));
    }
    await t.pump(const Duration(seconds: 3));
    // The end screen too.
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    h.dispose();
  });
}
