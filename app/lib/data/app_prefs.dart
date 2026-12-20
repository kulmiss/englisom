import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Phone-only settings, saved on the device.
class AppPrefs {
  const AppPrefs({
    this.themeMode = ThemeMode.system,
    this.sounds = true,
    this.haptics = true,
    this.autoplayAudio = true,
    this.reminder = const TimeOfDay(hour: 20, minute: 0),
    this.wifiOnlyDownloads = false,
  });

  final ThemeMode themeMode;
  final bool sounds;
  final bool haptics;
  final bool autoplayAudio;
  final TimeOfDay reminder;
  final bool wifiOnlyDownloads;

  AppPrefs copyWith({
    ThemeMode? themeMode,
    bool? sounds,
    bool? haptics,
    bool? autoplayAudio,
    TimeOfDay? reminder,
    bool? wifiOnlyDownloads,
  }) => AppPrefs(
    themeMode: themeMode ?? this.themeMode,
    sounds: sounds ?? this.sounds,
    haptics: haptics ?? this.haptics,
    autoplayAudio: autoplayAudio ?? this.autoplayAudio,
    reminder: reminder ?? this.reminder,
    wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
  );
}

/// Set in main() after SharedPreferences loads. Null in tests = memory only.
final sharedPrefsProvider = Provider<SharedPreferences?>((ref) => null);

class AppPrefsNotifier extends Notifier<AppPrefs> {
  SharedPreferences? get _sp => ref.read(sharedPrefsProvider);

  @override
  AppPrefs build() {
    final sp = ref.watch(sharedPrefsProvider);
    if (sp == null) return const AppPrefs();
    return AppPrefs(
      themeMode: ThemeMode.values[sp.getInt('themeMode') ?? 0],
      sounds: sp.getBool('sounds') ?? true,
      haptics: sp.getBool('haptics') ?? true,
      autoplayAudio: sp.getBool('autoplayAudio') ?? true,
      reminder: TimeOfDay(
        hour: sp.getInt('reminderHour') ?? 20,
        minute: sp.getInt('reminderMinute') ?? 0,
      ),
      wifiOnlyDownloads: sp.getBool('wifiOnly') ?? false,
    );
  }

  void setThemeMode(ThemeMode m) {
    state = state.copyWith(themeMode: m);
    _sp?.setInt('themeMode', m.index);
  }

  void setSounds(bool v) {
    state = state.copyWith(sounds: v);
    _sp?.setBool('sounds', v);
  }

  void setHaptics(bool v) {
    state = state.copyWith(haptics: v);
    _sp?.setBool('haptics', v);
  }

  void setAutoplay(bool v) {
    state = state.copyWith(autoplayAudio: v);
    _sp?.setBool('autoplayAudio', v);
  }

  void setReminder(TimeOfDay t) {
    state = state.copyWith(reminder: t);
    _sp?.setInt('reminderHour', t.hour);
    _sp?.setInt('reminderMinute', t.minute);
  }

  void setWifiOnly(bool v) {
    state = state.copyWith(wifiOnlyDownloads: v);
    _sp?.setBool('wifiOnly', v);
  }
}

final appPrefsProvider = NotifierProvider<AppPrefsNotifier, AppPrefs>(
  AppPrefsNotifier.new,
);
