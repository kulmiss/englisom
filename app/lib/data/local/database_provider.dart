import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';

/// The offline database. Set in main(); null in tests (memory only).
final databaseProvider = Provider<AppDatabase?>((ref) => null);
