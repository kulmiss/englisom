import 'dart:io';

import 'package:englisom/app.dart';
import 'package:englisom/core/audio.dart';
import 'package:englisom/core/l10n/so.dart';
import 'package:englisom/core/theme/app_theme.dart';
import 'package:englisom/data/app_prefs.dart';
import 'package:englisom/features/home/path_node.dart';
import 'package:englisom/features/lesson/end_screens.dart';
import 'package:englisom/features/lesson/lesson_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// Remembers the sounds instead of playing them.
class _FakePlayer implements SoundPlayer {
  final played = <Sfx>[];
  @override
  Future<void> effect(Sfx sound) async => played.add(sound);
  @override
  Future<bool> play(String source, {double rate = 1}) async => true;
  @override
  Future<void> stop() async {}
}

void main() {
  test('every sound has a small file', () {
    for (final s in Sfx.values) {
      final file = File('assets/sounds/${s.name}.wav');
      expect(file.existsSync(), isTrue, reason: s.name);
      expect(file.lengthSync(), lessThan(100 * 1024), reason: s.name);
    }
  });

  testWidgets('tabs make a sound, unless sounds are off', (t) async {
    final player = _FakePlayer();
    final c = ProviderContainer(
      overrides: [startOnHome, soundPlayerProvider.overrideWithValue(player)],
    );
    addTearDown(c.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(container: c, child: const EngliSomApp()),
    );
    await t.pumpAndSettle();

    await t.tap(find.text(So.tabShop));
    await t.pumpAndSettle();
    expect(player.played, [Sfx.tap]);

    c.read(appPrefsProvider.notifier).setSounds(false);
    await t.pumpAndSettle();
    await t.tap(find.text(So.tabReview));
    await t.pumpAndSettle();
    expect(player.played, [Sfx.tap]);
  });

  for (final (passed, sound) in [
    (null, Sfx.complete),
    (true, Sfx.complete),
    (false, Sfx.fail),
  ]) {
    testWidgets(
      'the end of a lesson plays $sound once (test passed: $passed)',
      (t) async {
        final player = _FakePlayer();
        await t.pumpWidget(
          ProviderScope(
            overrides: [soundPlayerProvider.overrideWithValue(player)],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: LessonDoneScreen(
                summary: LessonSummary(
                  points: 50,
                  accuracy: .8,
                  duration: const Duration(minutes: 2),
                  wordsLearned: 5,
                  dailyGoalReached: false,
                  perfect: false,
                  testPassed: passed,
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(player.played, [sound]);
      },
    );
  }

  for (final still in [false, true]) {
    testWidgets('a chest that opens plays once (less motion: $still)', (
      t,
    ) async {
      final player = _FakePlayer();
      Widget app(NodeKind kind) => ProviderScope(
        overrides: [soundPlayerProvider.overrideWithValue(player)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: still),
            child: Center(
              child: PathNode(kind: kind, onTap: () {}, semanticLabel: 'c'),
            ),
          ),
        ),
      );
      await t.pumpWidget(app(NodeKind.chest));
      await t.pumpAndSettle();
      expect(player.played, isEmpty);
      await t.pumpWidget(app(NodeKind.chestOpen));
      await t.pumpAndSettle();
      expect(player.played, [Sfx.chest]);
    });
  }
}
