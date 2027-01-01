import 'package:englisom/app.dart';
import 'package:englisom/core/l10n/so.dart';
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

  // First start with no internet: the course cannot load.
  for (final r in [
    '/home',
    '/review',
    '/words',
    '/shop',
    '/profile',
    '/lesson/5',
  ]) {
    testWidgets('$r works when the course cannot load', (t) async {
      final c = ProviderContainer(
        overrides: [
          routerProvider.overrideWith((ref) => buildRouter(initialLocation: r)),
          levelProvider.overrideWith((ref) async => throw Exception('offline')),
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

  testWidgets('the Review tab offers a retry when the course cannot load', (
    t,
  ) async {
    var fail = true;
    final c = ProviderContainer(
      overrides: [
        routerProvider.overrideWith(
          (ref) => buildRouter(initialLocation: '/review'),
        ),
        levelProvider.overrideWith(
          (ref) async => fail ? throw Exception('offline') : mockLevel,
        ),
      ],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pump(const Duration(seconds: 2));
    fail = false;
    await t.tap(find.text(So.tryAgain.toUpperCase()));
    await t.pump(const Duration(seconds: 2));
    expect(find.text(So.tabReview), findsWidgets);
  });
}
