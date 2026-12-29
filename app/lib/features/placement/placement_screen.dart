import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/celebration.dart';
import '../../core/widgets/fill_or_scroll.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/sound_on_show.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/app_prefs.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/sync.dart';
import '../lesson/widgets.dart';
import 'placement.dart';

/// Placement test: intro, questions unit by unit, then the result.
class PlacementScreen extends ConsumerStatefulWidget {
  const PlacementScreen({super.key});

  @override
  ConsumerState<PlacementScreen> createState() => _PlacementScreenState();
}

class _PlacementScreenState extends ConsumerState<PlacementScreen> {
  PlacementTest? _test;

  /// For tests: the running test.
  @visibleForTesting
  PlacementTest? get test => _test;
  bool _saved = false;
  int _number = 1;

  void _start() {
    final level = ref.read(levelProvider).value;
    final plus = ref.read(progressProvider).isPlusAt(DateTime.now());
    final units = level == null
        ? const <Never>[]
        : PlacementTest.testable(level, plus: plus);
    setState(() => _test = PlacementTest(units));
    _speakIfEnglish();
  }

  void _speakIfEnglish() {
    final q = _test?.current;
    if (q != null && q.toSomali && ref.read(appPrefsProvider).autoplayAudio) {
      ref.read(audioProvider).speakWord(q.item);
    }
  }

  void _answer(String option) {
    final t = _test!;
    t.answer(option);
    setState(() => _number++);
    if (t.isOver) {
      _save();
    } else {
      _speakIfEnglish();
    }
  }

  /// Saves the passed units once (also when the learner leaves early).
  void _save() {
    if (_saved) return;
    _saved = true;
    ref.read(appPrefsProvider.notifier).setPlacementDone();
    final t = _test;
    if (t == null || t.passed.isEmpty) return;
    final progress = ref.read(progressProvider.notifier);
    for (final e in t.passed.entries) {
      progress.passUnitTest(unitId: e.key, answers: e.value);
    }
    ref.read(syncProvider.notifier).sync();
  }

  void _leave() {
    if (_test != null) _save();
    context.go('/home');
  }

  void _notNow() {
    ref.read(appPrefsProvider.notifier).setPlacementDone();
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final t = _test;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: switch (t) {
              null => _Intro(onStart: _start, onNotNow: _notNow),
              _ when t.isOver => _Result(
                skipped: t.passed.length,
                testable: t.units.isNotEmpty,
                onDone: () => context.go('/home'),
              ),
              _ => _Question(
                test: t,
                number: _number,
                onClose: _leave,
                onAnswer: _answer,
                onSpeak: ref.read(audioProvider).speakWord,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.onStart, required this.onNotNow});
  final VoidCallback onStart;
  final VoidCallback onNotNow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FillOrScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          const Center(child: Geelo(size: 160)),
          const SizedBox(height: 20),
          Text(
            So.placementTitle,
            textAlign: TextAlign.center,
            style: AppText.display.copyWith(color: c.ink),
          ),
          const SizedBox(height: 8),
          Text(
            So.placementIntro,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.muted),
          ),
          const Spacer(),
          TactileButton(label: So.placementStart, onPressed: onStart),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onNotNow,
            child: Text(
              So.placementNotNow.toUpperCase(),
              style: AppText.label.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Question extends StatelessWidget {
  const _Question({
    required this.test,
    required this.number,
    required this.onClose,
    required this.onAnswer,
    required this.onSpeak,
  });

  final PlacementTest test;
  final int number;
  final VoidCallback onClose;
  final ValueChanged<String> onAnswer;
  final ValueChanged<WordItem> onSpeak;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final q = test.current!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: So.quit,
              onPressed: onClose,
              icon: Icon(Icons.close_rounded, color: c.muted),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: test.progress,
                  minHeight: 12,
                  color: c.primary,
                  backgroundColor: c.track,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(
          '${So.placementQuestion(number)} · ${So.unit} ${test.unit!.number}'
              .toUpperCase(),
          style: AppText.label.copyWith(color: c.primary),
        ),
        const SizedBox(height: 6),
        Text(So.placementMeaning, style: AppText.title.copyWith(color: c.ink)),
        const SizedBox(height: 16),
        Row(
          children: [
            Flexible(
              child: Text(
                q.prompt,
                style: AppText.display.copyWith(color: c.ink),
              ),
            ),
            if (q.toSomali)
              IconButton(
                tooltip: So.listen,
                onPressed: () => onSpeak(q.item),
                icon: Icon(Icons.volume_up_rounded, color: c.primary),
              ),
          ],
        ),
        const SizedBox(height: 20),
        for (final o in q.options)
          Padding(
            key: ValueKey('$number-$o'),
            padding: const EdgeInsets.only(bottom: 12),
            child: AnswerTile(
              onTap: () => onAnswer(o),
              child: Text(o, style: AppText.body.copyWith(color: c.ink)),
            ),
          ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    required this.skipped,
    required this.testable,
    required this.onDone,
  });

  final int skipped;
  final bool testable;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (String title, String body) = !testable
        ? (So.placementTitle, So.placementUnavailable)
        : skipped > 0
        ? (So.placementSkipped(skipped), So.placementSkippedBody)
        : (So.placementFromStart, So.placementFromStartBody);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: skipped > 0
              ? const CelebratingGeelo(size: 170)
              : const Geelo(size: 180),
        ),
        const SizedBox(height: 20),
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppText.display.copyWith(
            color: skipped > 0 ? c.goldText : c.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          body,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: c.muted),
        ),
        const Spacer(),
        TactileButton(label: So.continueBtn, onPressed: onDone),
      ],
    );
    return skipped > 0
        ? SoundOnShow(
            sound: Sfx.complete,
            child: Confetti(child: column),
          )
        : column;
  }
}
