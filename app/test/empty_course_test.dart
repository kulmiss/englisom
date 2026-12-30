import 'package:englisom/app.dart';
import 'package:englisom/core/router.dart';
import 'package:englisom/data/content_repository.dart';
import 'package:englisom/data/mock/mock_content.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

// No published units yet (a new course, or the admin hid them all):
// no screen may crash.
void main() {
  for (final r in [
    '/home',
    '/review',
    '/words',
    '/shop',
    '/profile',
    '/placement',
    '/lesson/-1',
    '/lesson/5',
  ]) {
    testWidgets('$r works with an empty course', (t) async {
      final c = ProviderContainer(
        overrides: [
          routerProvider.overrideWith((ref) => buildRouter(initialLocation: r)),
          levelProvider.overrideWith(
            (ref) async => mockLevel.withUnits(const []),
          ),
        ],
      );
      addTearDown(c.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(container: c, child: const EngliSomApp()),
      );
      await t.pump(const Duration(seconds: 2));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
    });
  }
}
