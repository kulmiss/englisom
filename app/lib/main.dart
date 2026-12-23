import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/app_info.dart';
import 'core/audio.dart';
import 'core/push.dart';
import 'core/reminders.dart';
import 'data/app_prefs.dart';
import 'data/auth.dart';
import 'data/local/app_database.dart';
import 'data/local/database_provider.dart';
import 'data/media_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  final info = await PackageInfo.fromPlatform();
  final files = await getApplicationSupportDirectory();
  final media = MediaCache(Directory('${files.path}/media'));
  await media.open();
  runApp(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(AppDatabase()),
        // Keep the sign-in after the app is closed (encrypted on the phone).
        tokenStoreProvider.overrideWithValue(SecureTokenStore()),
        remindersProvider.overrideWithValue(PhoneReminders()),
        appVersionProvider.overrideWithValue(info.version),
        mediaCacheProvider.overrideWithValue(media),
        soundPlayerProvider.overrideWithValue(PhoneSoundPlayer()),
        if (pushIsSetUp) pushProvider.overrideWithValue(FirebasePush()),
      ],
      child: const EngliSomApp(),
    ),
  );
}
