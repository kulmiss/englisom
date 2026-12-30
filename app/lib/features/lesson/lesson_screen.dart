import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/celebration.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/heart_counter.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/shiny_bar.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/progress.dart';
import 'engine.dart';
import 'exercises.dart';
import 'lesson_controller.dart';

/// Plays one lesson: word cards and questions, one at a time.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lessonId});

  final int lessonId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = lessonId == trialLessonId
        ? ref.watch(trialLessonProvider).whenData((_) => null)
        : ref.watch(levelProvider);
    return Scaffold(
      body: SafeArea(
        child: level.when(
          data: (l) =>
              l != null &&
                  (unitOfTest(lessonId) != null
                      ? findUnit(l, unitOfTest(lessonId)) == null
                      : !isMadeLesson(lessonId) &&
                            findLesson(l, lessonId) == null) &&
                  // Already playing: the lesson goes on, also when the map
                  // was loaded again meanwhile without it.
                  // ignore: deprecated_member_use
                  !ref.exists(lessonControllerProvider(lessonId))
              ? Center(
                  child: GeeloMessage(
                    title: So.errorTitle,
                    message: So.errorBody,
                    actionLabel: So.ok,
                    onAction: () => context.go('/home'),
                  ),
                )
              : _Player(lessonId: lessonId),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: GeeloMessage(
              title: So.errorTitle,
              message: So.errorBody,
              actionLabel: So.tryAgain,
              onAction: () => lessonId == trialLessonId
                  ? ref.invalidate(trialLessonProvider)
                  : ref.invalidate(levelProvider),
            ),
          ),
        ),
      ),
    );
  }
}

class _Player extends ConsumerStatefulWidget {
  const _Player({required this.lessonId});
  final int lessonId;

  @override
  ConsumerState<_Player> createState() => _PlayerState();
}

class _PlayerState extends ConsumerState<_Player> {
  Checked Function()? _check;

  /// The last answer, so its message stays the same while it slides away.
  LessonRun? _answered;

  LessonController get _ctrl =>
      ref.read(lessonControllerProvider(widget.lessonId).notifier);

  void _onCheck() {
    final checked = _check?.call();
    if (checked == null) return;
    final r = _ctrl.answer(checked.ok, typo: checked.typo);
    final audio = ref.read(audioProvider);
    if (r == AnswerResult.correct) {
      final run = ref.read(lessonControllerProvider(widget.lessonId));
      audio.correct(combo: comboMessage(run.combo) != null);
    } else {
      audio.wrong();
    }
  }

  void _onContinue() {
    final p = ref.read(progressProvider);
    // Review and practice go on at 0 hearts: "practice for a heart".
    final outOfHearts =
        !isMadeLesson(widget.lessonId) &&
        p.hearts == 0 &&
        !p.isPlusAt(DateTime.now());
    if (outOfHearts) {
      _ctrl.abandon();
      context.pushReplacement('/out-of-hearts');
      return;
    }
    _check = null;
    _ctrl.next();
  }

  Future<void> _confirmQuit() async {
    final c = context.colors;
    final quit = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        // Scrolls instead of overflowing on small phones with big text.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(So.quitTitle, style: AppText.heading.copyWith(color: c.ink)),
              const SizedBox(height: 6),
              Text(So.quitBody, style: AppText.body.copyWith(color: c.muted)),
              const SizedBox(height: 24),
              TactileButton(
                label: So.keepLearning,
                onPressed: () => Navigator.of(sheet).pop(false),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(true),
                child: Text(
                  So.quit.toUpperCase(),
                  style: AppText.label.copyWith(color: c.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (quit == true && mounted) {
      _ctrl.abandon();
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(lessonControllerProvider(widget.lessonId));
    final progress = ref.watch(progressProvider);
    final c = context.colors;

    ref.listen(lessonControllerProvider(widget.lessonId), (prev, next) {
      if (next.finished && !(prev?.finished ?? false)) {
        final summary = _ctrl.finish();
        context.pushReplacement('/lesson-done', extra: summary);
      }
    });

    if (run.queue.isEmpty) {
      return Center(
        child: GeeloMessage(
          mood: GeeloMood.cheer,
          title: So.reviewNone,
          message: So.reviewNoneBody,
          actionLabel: So.ok,
          onAction: () => context.go('/home'),
        ),
      );
    }
    final ex = run.current;
    final revealed = run.result != AnswerResult.none;
    if (revealed) _answered = run;
    final mood = switch (run.result) {
      AnswerResult.none => GeeloMood.happy,
      AnswerResult.correct => GeeloMood.cheer,
      AnswerResult.wrong => GeeloMood.sad,
    };
    final unitTitle = isMadeLesson(widget.lessonId)
        ? run.lesson.title
        : ref
                  .read(levelProvider)
                  .value
                  ?.units
                  .where((u) => u.id == run.lesson.unitId)
                  .firstOrNull
                  ?.title ??
              run.lesson.title;

    final step = ValueKey('step-${run.index}');
    final Widget body = switch (ex) {
      IntroCard() => IntroView(
        key: ValueKey(ex.item.id),
        item: ex.item,
        unitTitle: unitTitle,
      ),
      ChoiceExercise() => ChoiceView(
        ex: ex,
        revealed: revealed,
        mood: mood,
        onPending: _setCheck,
      ),
      TypingExercise() => TypingView(
        ex: ex,
        revealed: revealed,
        mood: mood,
        onPending: _setCheck,
      ),
      ListeningExercise() => ListeningView(
        ex: ex,
        revealed: revealed,
        onPending: _setCheck,
        onSkip: _ctrl.skipListening,
      ),
      SentenceExercise() => SentenceView(
        ex: ex,
        revealed: revealed,
        mood: mood,
        onPending: _setCheck,
      ),
      MatchingExercise() => MatchingView(ex: ex, onDone: _ctrl.matchingDone),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit();
      },
      child: Stack(
        children: [
          Column(
            children: [
              _TopBar(
                progress: run.progress,
                hearts: progress.hearts,
                unlimited: progress.isPlusAt(DateTime.now()),
                onClose: _confirmQuit,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: AnimatedSwitcher(
                    duration: reduceMotion(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    // From the top, so a short card does not jump.
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, ?current],
                    ),
                    transitionBuilder: (child, animation) =>
                        _slide(child, animation, isNew: child.key == step),
                    child: KeyedSubtree(
                      // A new key per step resets the answer widgets.
                      key: step,
                      child: body,
                    ),
                  ),
                ),
              ),
              if (ex is! MatchingExercise)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: ex is IntroCard
                      ? TactileButton(
                          label: So.next,
                          onPressed: () => _ctrl.markSeen(),
                        )
                      : TactileButton(
                          label: So.check,
                          tapSound: false,
                          style: TactileStyle.success,
                          onPressed: _check == null || revealed
                              ? null
                              : _onCheck,
                        ),
                ),
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: AnimatedSlide(
              offset: revealed && ex is! IntroCard && ex is! MatchingExercise
                  ? Offset.zero
                  : const Offset(0, 1.2),
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: _FeedbackSheet(
                run: _answered ?? run,
                bg: c,
                onContinue: _onContinue,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The new question comes in from the right and the old one leaves to the
  /// left. It only moves (no fading), which is cheap on any phone.
  Widget _slide(
    Widget child,
    Animation<double> animation, {
    required bool isNew,
  }) => IgnorePointer(
    ignoring: !isNew,
    child: SlideTransition(
      position: animation.drive(
        Tween(begin: Offset(isNew ? 1.2 : -1.2, 0), end: Offset.zero),
      ),
      child: RepaintBoundary(child: child),
    ),
  );

  void _setCheck(Checked Function()? check) {
    if (!mounted) return;
    setState(() => _check = check);
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.progress,
    required this.hearts,
    required this.unlimited,
    required this.onClose,
  });

  final double progress;
  final int hearts;
  final bool unlimited;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: So.quit,
            iconSize: 30,
            icon: Icon(Icons.close_rounded, color: c.muted),
            onPressed: onClose,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: ShinyBar(value: progress, color: c.success, track: c.track),
          ),
          const SizedBox(width: 14),
          HeartCounter(hearts: hearts, unlimited: unlimited),
        ],
      ),
    );
  }
}

class _FeedbackSheet extends StatelessWidget {
  const _FeedbackSheet({
    required this.run,
    required this.bg,
    required this.onContinue,
  });

  final LessonRun run;
  final AppColors bg;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final c = bg;
    final ok = run.result != AnswerResult.wrong;
    final ex = run.current;
    final answer = switch (ex) {
      ChoiceExercise() => ex.answer,
      TypingExercise() => ex.answer,
      ListeningExercise() => ex.answer,
      SentenceExercise() => ex.answer,
      _ => ex.item.english,
    };
    final color = ok ? c.success : c.red;
    final combo = ok ? comboMessage(run.combo) : null;
    final gained = run.gained;
    final explanation = ex.quiz?.explanation;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: ok ? c.successSoft : c.redSoft,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PopIn(
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      ok ? Icons.check_rounded : Icons.close_rounded,
                      color: c.surface,
                      size: 28,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    ok ? (combo ?? So.correctTitle) : So.wrongTitle,
                    style: AppText.heading.copyWith(color: color),
                  ),
                ),
                if (ok && gained > 0)
                  PopIn(
                    child: Text(
                      '+$gained',
                      style: AppText.heading.copyWith(color: c.goldText),
                    ),
                  ),
              ],
            ),
            if (!ok || run.lastTypo) ...[
              const SizedBox(height: 10),
              if (run.lastTypo)
                Text(So.typoNote, style: AppText.body.copyWith(color: c.ink)),
              Text(answer, style: AppText.heading.copyWith(color: c.ink)),
              if (ex.wordId != null) ...[
                const SizedBox(height: 4),
                Text(
                  '"${ex.item.english}" ${So.meaningIs} "${ex.item.somali}".',
                  style: AppText.body.copyWith(color: c.muted),
                ),
              ],
            ],
            if (explanation != null) ...[
              const SizedBox(height: 8),
              Text(explanation, style: AppText.body.copyWith(color: c.ink)),
            ],
            const SizedBox(height: 16),
            TactileButton(
              label: ok ? So.continueBtn : So.gotIt,
              style: ok ? TactileStyle.success : TactileStyle.red,
              onPressed: onContinue,
            ),
          ],
        ),
      ),
    );
  }
}
