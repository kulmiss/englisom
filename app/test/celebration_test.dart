import 'package:englisom/core/theme/app_colors.dart';
import 'package:englisom/core/widgets/celebration.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduce = false}) => MaterialApp(
  theme: ThemeData(extensions: const [AppColors.light]),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Scaffold(
      body: Confetti(child: Center(child: child)),
    ),
  ),
);

void main() {
  testWidgets('celebration plays once and then stops', (tester) async {
    await tester.pumpWidget(
      _app(const Column(children: [CelebratingGeelo(), CountUp(value: 40)])),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.binding.hasScheduledFrame, isTrue);
    // Settles: nothing keeps animating (no battery drain).
    await tester.pumpAndSettle();
    expect(find.text('40'), findsOneWidget);
  });

  testWidgets('less motion: shows the final state at once', (tester) async {
    await tester.pumpWidget(
      _app(const CountUp(value: 75, suffix: '%'), reduce: true),
    );
    expect(find.text('75%'), findsOneWidget);
  });
}
