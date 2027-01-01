import 'package:englisom/core/theme/app_theme.dart';
import 'package:englisom/core/widgets/flame.dart';
import 'package:englisom/core/widgets/heart_counter.dart';
import 'package:englisom/core/widgets/motion.dart';
import 'package:englisom/core/widgets/shiny_bar.dart';
import 'package:englisom/data/models.dart';
import 'package:englisom/features/lesson/end_screens.dart';
import 'package:englisom/features/lesson/engine.dart';
import 'package:englisom/features/lesson/exercises.dart';
import 'package:englisom/features/lesson/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduce = false}) => ProviderScope(
  child: MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduce),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

void main() {
  group('answer tile', () {
    Widget tile(TileState state) =>
        AnswerTile(onTap: null, state: state, child: const Text('Tufaax'));
    double x(WidgetTester t) => t.getTopLeft(find.text('Tufaax')).dx;

    testWidgets('a wrong answer shakes and comes back', (t) async {
      await t.pumpWidget(_app(tile(TileState.normal)));
      await t.pumpAndSettle();
      final start = x(t);
      await t.pumpWidget(_app(tile(TileState.wrong)));
      await t.pump();
      await t.pump(const Duration(milliseconds: 35));
      expect(x(t), isNot(closeTo(start, 1)));
      await t.pumpAndSettle();
      expect(x(t), closeTo(start, 1.1));
    });

    testWidgets('a right answer bounces once', (t) async {
      await t.pumpWidget(_app(tile(TileState.normal)));
      await t.pumpWidget(_app(tile(TileState.correct)));
      await t.pump();
      expect(t.hasRunningAnimations, isTrue);
      await t.pumpAndSettle();
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('less motion: no shake', (t) async {
      await t.pumpWidget(_app(tile(TileState.normal), reduce: true));
      final start = x(t);
      await t.pumpWidget(_app(tile(TileState.wrong), reduce: true));
      await t.pump();
      await t.pump(const Duration(milliseconds: 35));
      expect(x(t), closeTo(start, 1.1));
    });
  });

  testWidgets('nothing moves when a nudge first appears', (t) async {
    await t.pumpWidget(
      _app(const Nudge(kind: NudgeKind.shake, child: Text('a'))),
    );
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('a matched pair is green for a moment, then the game ends', (
    t,
  ) async {
    int? mistakes;
    await t.pumpWidget(
      _app(
        SingleChildScrollView(
          child: MatchingView(
            ex: MatchingExercise(const [
              WordItem(id: 1, english: 'cat', somali: 'bisad'),
              WordItem(id: 2, english: 'dog', somali: 'eey'),
            ]),
            onDone: (m) => mistakes = m,
          ),
        ),
      ),
    );
    TileState state(String key) =>
        t.widget<AnswerTile>(find.byKey(ValueKey(key))).state;

    await t.tap(find.text('cat'));
    await t.tap(find.text('bisad'));
    await t.pump();
    expect(state('en-1'), TileState.correct);
    expect(state('so-1'), TileState.correct);
    await t.pump(const Duration(milliseconds: 600));
    expect(state('en-1'), TileState.disabled);

    await t.tap(find.text('dog'));
    await t.tap(find.text('eey'));
    await t.pump();
    expect(mistakes, isNull);
    await t.pump(const Duration(milliseconds: 600));
    expect(mistakes, 0);
  });

  testWidgets('a lost heart breaks, a won heart does not', (t) async {
    Widget hearts(int n) => _app(HeartCounter(hearts: n, unlimited: false));
    final icon = find.byIcon(Icons.favorite_rounded);
    await t.pumpWidget(hearts(4));
    expect(icon, findsOneWidget);
    await t.pumpWidget(hearts(5));
    expect(t.hasRunningAnimations, isFalse);
    await t.pumpWidget(hearts(4));
    await t.pump(const Duration(milliseconds: 50));
    // The two halves and the new heart.
    expect(icon, findsNWidgets(3));
    await t.pumpAndSettle();
    expect(icon, findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('the bar shines when it grows, then stops', (t) async {
    Widget bar(double v, {bool reduce = false}) => _app(
      ShinyBar(value: v, color: Colors.green, track: Colors.grey),
      reduce: reduce,
    );
    await t.pumpWidget(bar(0.2));
    expect(t.hasRunningAnimations, isFalse);
    await t.pumpWidget(bar(0.4));
    await t.pump();
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    await t.pumpWidget(bar(0.6, reduce: true));
    await t.pump();
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('the flame flickers and rests, or stands still', (t) async {
    await t.pumpWidget(_app(const Flame()));
    await t.pump(const Duration(milliseconds: 600));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, isTrue);
    await t.pumpAndSettle();
    expect(t.hasRunningAnimations, isFalse);

    await t.pumpWidget(_app(const Flame(), reduce: true));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 100));
    expect(t.hasRunningAnimations, isFalse);
  });

  testWidgets('a bar grows to its value, at once with less motion', (t) async {
    var shown = -1.0;
    Widget bar(double v) => GrowTo(
      value: v,
      builder: (x) {
        shown = x;
        return const SizedBox();
      },
    );
    await t.pumpWidget(_app(bar(80)));
    expect(shown, 0);
    await t.pumpAndSettle();
    expect(shown, 80);
    await t.pumpWidget(_app(bar(40), reduce: true));
    await t.pump();
    expect(shown, 40);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('the streak fits a small phone, text size $scale', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const DailyGoalScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(Flame), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
