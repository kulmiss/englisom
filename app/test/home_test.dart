import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/pictures.dart';
import 'package:englisom/core/theme/app_theme.dart';
import 'package:englisom/core/widgets/geelo.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/data/progress.dart';
import 'package:englisom/features/home/home_header.dart';
import 'package:englisom/features/home/map_layout.dart';
import 'package:englisom/features/home/next_lesson_card.dart';
import 'package:englisom/features/home/path_node.dart';
import 'package:englisom/features/home/unit_banner.dart';
import 'package:englisom/features/home/unit_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  testWidgets('home shows stats, units and the BILOW button', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('380'), findsOneWidget);
    expect(find.text('Qoyska iyo saaxiibada'), findsOneWidget);
    expect(find.text(So.start.toUpperCase()), findsOneWidget);
  });

  testWidgets('tapping the current lesson on the map opens its sheet', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lesson-201')));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('Qoyska')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('5 ${So.words}')),
      findsOneWidget,
    );
  });

  testWidgets('a locked lesson says why it is locked', (tester) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('lesson-202')));
    await tester.pumpAndSettle();
    expect(find.text(So.lockedHint), findsOneWidget);
  });

  testWidgets('BILOW starts the lesson: the word card, then a question', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(So.start.toUpperCase()));
    await tester.pumpAndSettle();

    expect(find.text('Mother'), findsOneWidget);
    await tester.tap(find.text(So.next.toUpperCase()));
    await tester.pumpAndSettle();
    expect(find.text(So.pickPicture), findsOneWidget);
  });

  group('journey map', () {
    test('lessons climb from the bottom to the chest at the top', () {
      for (final lessons in [0, 1, 3, 10]) {
        final m = MapLayout(width: 360, lessons: lessons);
        expect(m.centers, hasLength(lessons + 1));
        expect(m.chest.dy, MapLayout.chestY);
        for (var i = 1; i < m.stops; i++) {
          expect(m.centers[i - 1].dy - m.centers[i].dy, greaterThan(100));
        }
        expect(m.height, greaterThan(m.centers.first.dy));
      }
    });

    test('a unit ends at a building it teaches, if it has one', () {
      const lesson = Lesson(
        id: 1,
        unitId: 1,
        title: 'a',
        items: [WordItem(id: 1, english: 'Hospital', somali: 'Isbitaal')],
      );
      const health = Unit(id: 1, number: 2, title: 'U', lessons: [lesson]);
      expect(landmarkOf(health), 'hospital');
      for (var n = 0; n < 12; n++) {
        final unit = Unit(id: n, number: n, title: 'U', lessons: const []);
        expect(pictureFor(landmarkOf(unit)), isNotNull);
      }
    });

    for (final (name, size, scale) in [
      ('a small phone', const Size(320, 568), 1.0),
      ('a small phone with big text', const Size(320, 568), 2.0),
      ('a tablet', const Size(800, 1280), 1.0),
    ]) {
      testWidgets('fits $name and shows the current lesson', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        await tester.pumpWidget(
          ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
        );
        await tester.pumpAndSettle();

        final node = tester.getRect(find.byKey(const ValueKey('lesson-201')));
        final card = tester.getRect(find.byType(NextLessonCard));
        expect(node.bottom, lessThan(card.top));
        expect(node.top, greaterThan(0));
      });
    }

    testWidgets('all lessons done: no card with BILOW', (tester) async {
      final container = homeContainer();
      addTearDown(container.dispose);
      container.read(progressProvider.notifier).state = UserProgress(
        completed: {
          for (final u in mockLevel.units)
            for (final l in u.lessons) l.id: 1.0,
        },
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const EngliSomApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(So.start.toUpperCase()), findsNothing);
      expect(find.byType(NextLessonCard), findsNothing);
    });

    /// Geelo's middle on the map, with the road hidden behind him.
    Offset geelo(WidgetTester t) => t.getCenter(
      find.descendant(of: find.byType(UnitMap), matching: find.byType(Geelo)),
    );

    for (final reduce in [false, true]) {
      testWidgets('Geelo hops to the next lesson (less motion: $reduce)', (
        tester,
      ) async {
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            FakeAccessibilityFeatures(disableAnimations: reduce);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final container = homeContainer();
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const EngliSomApp(),
          ),
        );
        await tester.pumpAndSettle();
        final before = geelo(tester);

        final progress = container.read(progressProvider.notifier);
        progress.state = progress.state.copyWith(
          completed: {...progress.state.completed, 201: 1.0},
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1));
        final start = geelo(tester);
        await tester.pumpAndSettle();
        final end = geelo(tester);
        // The next lesson is on the other side of the road.
        expect((end.dx - before.dx).abs(), greaterThan(100));
        expect(start.dx, closeTo(reduce ? end.dx : before.dx, 1));
      });
    }

    testWidgets(
      'the landscape folds while scrolling, with free space at the top',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(overrides: [startOnHome], child: const EngliSomApp()),
        );
        await tester.pumpAndSettle();
        double header() => tester
            .getSize(
              find.descendant(
                of: find.byType(HomeHeader),
                matching: find.byType(ClipPath),
              ),
            )
            .height;
        final open = header();
        final map = find.byType(ListView).first;

        await tester.drag(map, const Offset(0, 200));
        await tester.pumpAndSettle();
        expect(header(), lessThan(open - 50));
        // The numbers stay in view.
        expect(find.text('380').hitTestable(), findsOneWidget);

        final scroll = tester.widget<ListView>(map).controller!;
        scroll.jumpTo(0);
        await tester.pumpAndSettle();
        // Free space between the header and the top unit's name.
        expect(
          tester.getTopLeft(find.byType(UnitBanner).first).dy,
          greaterThan(header() + 16),
        );
      },
    );

    testWidgets('a chest that opens pops once', (tester) async {
      Widget node(NodeKind kind) => ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Center(
            child: PathNode(kind: kind, onTap: () {}, semanticLabel: 'chest'),
          ),
        ),
      );
      await tester.pumpWidget(node(NodeKind.chest));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pumpWidget(node(NodeKind.chestOpen));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
