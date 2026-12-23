import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../data/app_prefs.dart';
import '../data/media_cache.dart';
import '../data/models.dart';

/// Plays word audio, sound effects and vibration.
/// A word uses the recording from the admin panel when there is one. All
/// other words are spoken by the phone's own text-to-speech (TTS) voice, so
/// they work offline and add no audio files to the app.
abstract class AudioService {
  /// Says [text] in American English. [slow] speaks at about half speed.
  /// [url] and [slowUrl]: the recordings from the admin panel, if any.
  Future<void> speak(
    String text, {
    bool slow = false,
    String? url,
    String? slowUrl,
  });
  void correct();
  void wrong();
}

extension SpeakWord on AudioService {
  Future<void> speakWord(WordItem w, {bool slow = false}) =>
      speak(w.english, slow: slow, url: w.audioUrl, slowUrl: w.audioSlowUrl);
}

/// Plays audio files. Set in main(); null in tests (nothing to play with).
abstract class SoundPlayer {
  /// Plays a recording: a file on the phone or a web address. False when it
  /// cannot be played (for example offline).
  Future<bool> play(String source, {double rate = 1});

  /// A short sound from assets/sounds.
  Future<void> effect(String name);
  Future<void> stop();
}

class PhoneSoundPlayer implements SoundPlayer {
  late final _voice = AudioPlayer();
  late final _effects = AudioPlayer();
  Future<void>? _ready;

  /// Never wait longer than this for a recording on a slow network: the
  /// phone's own voice says the word instead.
  static const _patience = Duration(seconds: 2);

  Future<void> _setUp() => _ready ??= () async {
    // The short sounds must not stop the learner's music or the word.
    await _effects.setAudioContext(
      AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
    );
    await _effects.setPlayerMode(PlayerMode.lowLatency);
  }();

  @override
  Future<bool> play(String source, {double rate = 1}) async {
    try {
      await _voice.stop();
      await _voice
          .play(
            source.startsWith('http')
                ? UrlSource(source)
                : DeviceFileSource(source),
          )
          .timeout(_patience);
      if (rate != 1) await _voice.setPlaybackRate(rate);
      return true;
    } catch (_) {
      await stop();
      return false;
    }
  }

  @override
  Future<void> effect(String name) async {
    try {
      await _setUp();
      await _effects.stop();
      await _effects.play(AssetSource('sounds/$name.wav'), volume: .5);
    } catch (_) {
      // Only a nice extra.
    }
  }

  @override
  Future<void> stop() async {
    try {
      await _voice.stop();
    } catch (_) {}
  }
}

final soundPlayerProvider = Provider<SoundPlayer?>((ref) => null);

class SimpleAudioService implements AudioService {
  SimpleAudioService({
    this.haptics = true,
    this.sounds = true,
    this.player,
    this.cache,
    FlutterTts? tts,
  }) : _tts = tts ?? _shared;

  /// One TTS engine for the whole app. Creating it is cheap, but setting
  /// it up again on every word would make the first sound slow.
  static final FlutterTts _shared = FlutterTts();
  static Future<bool>? _ready;

  final bool haptics;
  final bool sounds;
  final SoundPlayer? player;
  final MediaCache? cache;
  final FlutterTts _tts;

  /// Goes up with each word, so a slow one never talks over the next.
  int _turn = 0;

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
  Future<void> speak(
    String text, {
    bool slow = false,
    String? url,
    String? slowUrl,
  }) async {
    final turn = ++_turn;
    final recording = slow ? slowUrl ?? url : url;
    if (recording != null && player != null) {
      final ready = await _setUp();
      if (ready) await _quiet();
      final played = await player!.play(
        cache?.pathFor(recording) ?? recording,
        // No slow recording: play the normal one slower.
        rate: slow && slowUrl == null ? 0.6 : 1,
      );
      if (played || turn != _turn) return;
    } else {
      await player?.stop();
    }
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

  Future<void> _quiet() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  @override
  void correct() {
    if (haptics) HapticFeedback.lightImpact();
    if (sounds) player?.effect('correct');
  }

  @override
  void wrong() {
    if (haptics) HapticFeedback.mediumImpact();
    if (sounds) player?.effect('wrong');
  }
}

final audioProvider = Provider<AudioService>(
  (ref) => SimpleAudioService(
    haptics: ref.watch(appPrefsProvider.select((p) => p.haptics)),
    sounds: ref.watch(appPrefsProvider.select((p) => p.sounds)),
    player: ref.watch(soundPlayerProvider),
    cache: ref.watch(mediaCacheProvider),
  ),
);
