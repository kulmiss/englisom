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
    this.remindersOn = true,
    this.wifiOnlyDownloads = false,
    this.onboarded = false,
    this.learningReason,
    this.selfLevel,
    this.placementDone = false,
  });

  final ThemeMode themeMode;
  final bool sounds;
  final bool haptics;
  final bool autoplayAudio;
  final TimeOfDay reminder;

  /// Daily study reminder on or off.
  final bool remindersOn;
  final bool wifiOnlyDownloads;

  /// The learner finished the welcome steps.
  final bool onboarded;

  /// Why they learn: work, study, travel, family or fun.
  final String? learningReason;

  /// How much English they said they know (0 = none, 3 = good).
  final int? selfLevel;

  /// The placement test was taken or turned down (hide the offer).
  final bool placementDone;

  AppPrefs copyWith({
    ThemeMode? themeMode,
    bool? sounds,
    bool? haptics,
    bool? autoplayAudio,
    TimeOfDay? reminder,
    bool? remindersOn,
    bool? wifiOnlyDownloads,
    bool? onboarded,
    String? learningReason,
    int? selfLevel,
    bool? placementDone,
  }) => AppPrefs(
    themeMode: themeMode ?? this.themeMode,
    sounds: sounds ?? this.sounds,
    haptics: haptics ?? this.haptics,
    autoplayAudio: autoplayAudio ?? this.autoplayAudio,
    reminder: reminder ?? this.reminder,
    remindersOn: remindersOn ?? this.remindersOn,
    wifiOnlyDownloads: wifiOnlyDownloads ?? this.wifiOnlyDownloads,
    onboarded: onboarded ?? this.onboarded,
    learningReason: learningReason ?? this.learningReason,
    selfLevel: selfLevel ?? this.selfLevel,
    placementDone: placementDone ?? this.placementDone,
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
      remindersOn: sp.getBool('remindersOn') ?? true,
      wifiOnlyDownloads: sp.getBool('wifiOnly') ?? false,
      onboarded: sp.getBool('onboarded') ?? false,
      learningReason: sp.getString('learningReason'),
      selfLevel: sp.getInt('selfLevel'),
      placementDone: sp.getBool('placementDone') ?? false,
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

  void setRemindersOn(bool v) {
    state = state.copyWith(remindersOn: v);
    _sp?.setBool('remindersOn', v);
  }

  void setOnboarded(bool v) {
    state = state.copyWith(onboarded: v);
    _sp?.setBool('onboarded', v);
  }

  void setLearningReason(String v) {
    state = state.copyWith(learningReason: v);
    _sp?.setString('learningReason', v);
  }

  void setSelfLevel(int v) {
    state = state.copyWith(selfLevel: v);
    _sp?.setInt('selfLevel', v);
  }

  void setPlacementDone() {
    state = state.copyWith(placementDone: true);
    _sp?.setBool('placementDone', true);
  }

  void setWifiOnly(bool v) {
    state = state.copyWith(wifiOnlyDownloads: v);
    _sp?.setBool('wifiOnly', v);
  }
}

final appPrefsProvider = NotifierProvider<AppPrefsNotifier, AppPrefs>(
  AppPrefsNotifier.new,
);
