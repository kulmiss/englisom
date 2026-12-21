import 'package:englisom/app.dart';
import 'package:englisom/core/router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Starts the app on Home (skips splash and onboarding).
final startOnHome = routerProvider.overrideWith(
  (ref) => buildRouter(initialLocation: '/home'),
);

/// A container for widget tests that start on Home.
ProviderContainer homeContainer() =>
    ProviderContainer(overrides: [startOnHome]);
