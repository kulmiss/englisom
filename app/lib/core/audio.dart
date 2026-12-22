import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/app_prefs.dart';

/// Plays word audio, sound effects and vibration.
/// Words are spoken by the phone's own text-to-speech (TTS) voice, so it
/// works offline and adds no audio files to the app.
abstract class AudioService {
  /// Says [text] in American English. [slow] speaks at about half speed.
  Future<void> speak(String text, {bool slow = false});
  void correct();
  void wrong();
}

class SimpleAudioService implements AudioService {
  SimpleAudioService({this.haptics = true, FlutterTts? tts})
    : _tts = tts ?? _shared;

  /// One TTS engine for the whole app. Creating it is cheap, but setting
  /// it up again on every word would make the first sound slow.
  static final FlutterTts _shared = FlutterTts();
  static Future<bool>? _ready;

  final bool haptics;
  final FlutterTts _tts;

  /// Sets the language once. Returns false when the phone has no TTS
  /// engine (or no English voice); then [speak] stays silent.
  Future<bool> _setUp() => _ready ??= () async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.awaitSpeakCompletion(false);
      return true;
    } catch (_) {
      return false;
    }
  }();

  @override
  Future<void> speak(String text, {bool slow = false}) async {
    if (text.trim().isEmpty || !await _setUp()) return;
    try {
      await _tts.stop();
      // 0.5 is normal speed on Android; 0.25 is clear and slow.
      await _tts.setSpeechRate(slow ? 0.25 : 0.5);
      await _tts.speak(text);
    } catch (_) {
      // A missing or broken TTS engine must never stop a lesson.
    }
  }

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
