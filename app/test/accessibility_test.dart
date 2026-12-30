import 'package:englisom/app.dart';
import 'package:englisom/core/router.dart';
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
}
