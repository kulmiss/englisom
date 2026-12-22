import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/reminders.dart';
import 'data/app_prefs.dart';
import 'data/auth.dart';
import 'data/local/app_database.dart';
import 'data/local/database_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(AppDatabase()),
        // Keep the sign-in after the app is closed (encrypted on the phone).
        tokenStoreProvider.overrideWithValue(SecureTokenStore()),
        remindersProvider.overrideWithValue(PhoneReminders()),
      ],
      child: const EngliSomApp(),
    ),
  );
}
