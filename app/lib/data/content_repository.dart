import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mock/mock_content.dart';
import 'models.dart';

/// Gives the app its lessons. Today it uses mock data.
/// Later: API first, then the offline Drift copy.
abstract class ContentRepository {
  Future<Level> getLevel(String code);
}

class MockContentRepository implements ContentRepository {
  @override
  Future<Level> getLevel(String code) async => mockLevel;
}

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => MockContentRepository(),
);

/// The current level (A1 for v1).
final levelProvider = FutureProvider<Level>(
  (ref) => ref.watch(contentRepositoryProvider).getLevel('A1'),
);
