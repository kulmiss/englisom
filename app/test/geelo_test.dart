import 'package:englisom/core/widgets/geelo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Geelo geelo, {bool reduce = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Center(child: geelo),
  ),
);

/// True if Geelo moves at any time in the next 5 seconds.
Future<bool> _moves(WidgetTester tester) async {
  for (var i = 0; i < 50; i++) {
    await tester.pump(const Duration(milliseconds: 100));
    if (tester.hasRunningAnimations) return true;
  }
  return false;
}

void main() {
  testWidgets('breathes, rests, and breathes again', (tester) async {
    await tester.pumpWidget(_app(const Geelo()));
    expect(await _moves(tester), isTrue);
    // He rests between breaths, so the phone can rest too.
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
    expect(await _moves(tester), isTrue);
  });

  testWidgets('reacts at once when his mood changes', (tester) async {
    for (final mood in [GeeloMood.cheer, GeeloMood.sad]) {
      await tester.pumpWidget(_app(const Geelo()));
      await tester.pumpAndSettle();
      await tester.pumpWidget(_app(Geelo(mood: mood)));
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('stands still with less motion or animate: false', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Geelo(), reduce: true));
    expect(await _moves(tester), isFalse);
    await tester.pumpWidget(
      _app(const Geelo(mood: GeeloMood.sad), reduce: true),
    );
    expect(await _moves(tester), isFalse);
    await tester.pumpWidget(_app(const Geelo(animate: false)));
    expect(await _moves(tester), isFalse);
  });
}
