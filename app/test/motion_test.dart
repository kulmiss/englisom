import 'package:englisom/core/theme/app_theme.dart';
import 'package:englisom/core/widgets/motion.dart';
import 'package:englisom/data/models.dart';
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
}
