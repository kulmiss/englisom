import 'package:englisom/core/audio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'speaks the English word with the phone voice, slow when asked',
    () async {
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (
            c,
          ) async {
            calls.add(c);
            return 1;
          });

      final audio = SimpleAudioService(haptics: false);
      await audio.speak('apple', slow: true);
      await audio.speak('   ');

      expect(calls.map((c) => c.method), contains('setLanguage'));
      expect(
        calls.firstWhere((c) => c.method == 'setLanguage').arguments,
        'en-US',
      );
      expect(
        calls.firstWhere((c) => c.method == 'setSpeechRate').arguments,
        0.25,
      );
      // Empty text is not spoken.
      expect(calls.where((c) => c.method == 'speak').map((c) => c.arguments), [
        'apple',
      ]);
    },
  );
}
