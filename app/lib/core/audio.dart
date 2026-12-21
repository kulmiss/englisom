import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_prefs.dart';

/// Plays word audio, sound effects and vibration.
/// Word audio files (Opus) come with the offline lesson packs in a later
/// step; until then [play] does nothing.
abstract class AudioService {
  Future<void> play(String? url, {bool slow = false});
  void correct();
  void wrong();
}

class SimpleAudioService implements AudioService {
  SimpleAudioService({this.haptics = true});
  final bool haptics;

  @override
  Future<void> play(String? url, {bool slow = false}) async {}

  @override
  void correct() {
    if (haptics) HapticFeedback.lightImpact();
  }

  @override
  void wrong() {
    if (haptics) HapticFeedback.mediumImpact();
  }
}

final audioProvider = Provider<AudioService>(
  (ref) => SimpleAudioService(
    haptics: ref.watch(appPrefsProvider.select((p) => p.haptics)),
  ),
);
