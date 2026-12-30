import 'package:englisom/app.dart';
import 'package:englisom/core/router.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// A small, cheap phone (320 x 568) with normal, bigger and very big text.
// An overflow or a layout error fails these tests.
const _sizes = [1.0, 1.3, 2.0];

void _smallPhone(WidgetTester t, double scale) {
  t.view.physicalSize = const Size(320, 568);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
}

Future<ProviderContainer> _start(WidgetTester t, String route) async {
  final c = ProviderContainer(
    overrides: [
      routerProvider.overrideWith((ref) => buildRouter(initialLocation: route)),
    ],
  );
  addTearDown(c.dispose);
  // Big numbers and no hearts, so every part of every screen shows.
  c.read(progressProvider.notifier).state = const UserProgress(
    hearts: 0,
    streak: 1234,
    points: 123456,
  );
  await t.pumpWidget(
    UncontrolledProviderScope(container: c, child: const EngliSomApp()),
  );
  await t.pump(const Duration(seconds: 1));
  await t.pump(const Duration(seconds: 3));
  return c;
}

void main() {
  for (final scale in _sizes) {
    for (final route in [
      '/welcome',
      '/sign-in',
      '/home',
      '/placement',
      '/stories',
      '/settings',
      '/daily-goal',
      '/out-of-hearts',
      '/onboarding',
      '/review',
      '/words',
      '/shop',
      '/profile',
      '/story/1',
    ]) {
      testWidgets('$route fits a small phone, text size $scale', (t) async {
        _smallPhone(t, scale);
        await _start(t, route);
        final scroll = find.byType(Scrollable);
        if (scroll.evaluate().isNotEmpty) {
          await t.drag(scroll.first, const Offset(0, -2000));
          await t.pump(const Duration(seconds: 2));
        }
      });
    }

    for (final (name, lessonId) in [
      ('a lesson', mockLevel.units.first.lessons.first.id),
      ('a review', reviewLessonId),
      ('a unit test', unitTestLessonId(mockLevel.units.first.id)),
    ]) {
      testWidgets('$name and its end screen fit a small phone, '
          'text size $scale', (t) async {
        _smallPhone(t, scale);
        final c = await _start(t, '/home');
        c.read(routerProvider).push('/lesson/$lessonId');
        await t.pumpAndSettle();
        final ctrl = c.read(lessonControllerProvider(lessonId).notifier);
        // Every question once (some wrong), then the end screen.
        for (var n = 0; n < 200; n++) {
          final s = c.read(lessonControllerProvider(lessonId));
          if (s.finished || s.queue.isEmpty) break;
          switch (s.current) {
            case IntroCard():
              ctrl.markSeen();
            case MatchingExercise():
              ctrl.matchingDone(0);
            default:
              ctrl.answer(n.isEven);
              await t.pump(const Duration(milliseconds: 600));
              ctrl.next();
          }
          await t.pump(const Duration(milliseconds: 600));
        }
        await t.pump(const Duration(seconds: 3));
      });
    }
  }

  testWidgets('a long grammar tip fits a small phone', (t) async {
    _smallPhone(t, 2.0);
    // Every unit gets a long tip, whichever button is pressed.
    final units = [
      for (final u in mockLevel.units)
        Unit(
          id: u.id,
          number: u.number,
          title: u.title,
          lessons: u.lessons,
          grammarTip: List.filled(30, 'Talo dheer oo naxwe ah.').join(' '),
        ),
    ];
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/home'),
        ),
        levelProvider.overrideWith((ref) async => mockLevel.withUnits(units)),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 2));
    // The header covers the button in this small view: press it directly.
    t
        .widget<GestureDetector>(
          find
              .descendant(
                of: find.bySemanticsLabel(So.grammarTip).first,
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onTap!();
    await t.pump(const Duration(seconds: 1));
    expect(
      find.textContaining('Talo dheer', skipOffstage: false),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });

  Future<void> openAt(WidgetTester t, String route) async {
    _smallPhone(t, 2.0);
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: route),
        ),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 2));
  }

  testWidgets('the delete-account sheet fits a small phone', (t) async {
    await openAt(t, '/settings');
    await t.scrollUntilVisible(find.text(So.deleteAccount), 200);
    await t.tap(find.text(So.deleteAccount));
    await t.pump(const Duration(seconds: 1));
    expect(t.takeException(), isNull);
  });

  testWidgets('the quit-lesson sheet fits a small phone', (t) async {
    await openAt(t, '/lesson/${mockLevel.units.first.lessons.first.id}');
    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    expect(find.text(So.quitTitle), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a lesson of long phrases fits a small phone', (t) async {
    _smallPhone(t, 2.0);
    final first = mockLevel.units.first;
    final words = [
      for (var n = 0; n < 4; n++)
        WordItem(
          id: 9000 + n,
          english: 'Could you please tell me where the nearest hospital is $n?',
          somali:
              'Fadlan ma ii sheegi kartaa halka uu ku yaal isbitaalka '
              'ugu dhow $n?',
          example: 'Excuse me, could you please tell me where it is $n?',
          exampleSomali: 'Iga raali ahow, fadlan ma ii sheegi kartaa $n?',
          isPhrase: true,
        ),
    ];
    final lesson = Lesson(
      id: 9000,
      unitId: first.id,
      title: 'Weedho aad u dheer oo lagu tijaabinayo shaashad yar',
      items: words,
    );
    final unit = Unit(
      id: first.id,
      number: first.number,
      title: first.title,
      lessons: [lesson, ...first.lessons],
    );
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/home'),
        ),
        levelProvider.overrideWith(
          (ref) async =>
              mockLevel.withUnits([unit, ...mockLevel.units.skip(1)]),
        ),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 2));
    c.read(routerProvider).push('/lesson/9000');
    await t.pumpAndSettle();
    final ctrl = c.read(lessonControllerProvider(9000).notifier);
    for (var n = 0; n < 200; n++) {
      final s = c.read(lessonControllerProvider(9000));
      if (s.finished || s.queue.isEmpty) break;
      switch (s.current) {
        case IntroCard():
          ctrl.markSeen();
        case MatchingExercise():
          ctrl.matchingDone(0);
        default:
          ctrl.answer(n.isEven);
          await t.pump(const Duration(milliseconds: 600));
          ctrl.next();
      }
      await t.pump(const Duration(milliseconds: 600));
    }
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('the name sheet fits a small phone with the keyboard open', (
    t,
  ) async {
    _smallPhone(t, 2.0);
    final c = await _start(t, '/profile');
    c.read(progressProvider.notifier).state = c
        .read(progressProvider)
        .copyWith(name: 'Hodan');
    await t.pump();
    await t.tap(find.text('Hodan'));
    await t.pump(const Duration(seconds: 1));
    // The phone keyboard takes the lower part of the screen.
    t.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(t.view.resetViewInsets);
    await t.pump(const Duration(seconds: 1));
    expect(find.text(So.editName), findsOneWidget);
  });

  testWidgets('typing answers fit a small phone with the keyboard open', (
    t,
  ) async {
    _smallPhone(t, 2.0);
    addTearDown(t.view.resetViewInsets);
    final c = await _start(t, '/home');
    var typed = 0;
    for (final lesson in mockLevel.units.first.lessons) {
      final id = lesson.id;
      c.read(routerProvider).push('/lesson/$id');
      await t.pumpAndSettle();
      final ctrl = c.read(lessonControllerProvider(id).notifier);
      for (var n = 0; n < 200; n++) {
        final s = c.read(lessonControllerProvider(id));
        if (s.finished || s.queue.isEmpty) break;
        if (s.current is TypingExercise) {
          typed++;
          t.view.viewInsets = const FakeViewPadding(bottom: 260);
          await t.pump(const Duration(milliseconds: 600));
          t.view.resetViewInsets();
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
      c.read(routerProvider).go('/home');
      await t.pump(const Duration(seconds: 3));
      if (typed > 0) break;
    }
    expect(typed, greaterThan(0));
  });
}
