import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/sound_on_show.dart';
import '../../core/widgets/tactile_button.dart';
import '../lesson/exercises.dart' show QuestionHeader;
import '../lesson/widgets.dart';
import 'story_data.dart';

/// Plays one story: the lines come one by one, then a few questions.
class StoryScreen extends ConsumerWidget {
  const StoryScreen({super.key, required this.storyId});
  final int storyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: ref
            .watch(storiesProvider)
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => _notFound(context),
              data: (all) {
                final story = all.where((s) => s.id == storyId).firstOrNull;
                return story == null
                    ? _notFound(context)
                    : StoryPlayer(story: story);
              },
            ),
      ),
    );
  }

  Widget _notFound(BuildContext context) => Center(
    child: GeeloMessage(
      title: So.errorTitle,
      message: So.errorBody,
      actionLabel: So.ok,
      onAction: () => context.pop(),
    ),
  );
}

class StoryPlayer extends ConsumerStatefulWidget {
  const StoryPlayer({super.key, required this.story});
  final Story story;

  @override
  ConsumerState<StoryPlayer> createState() => _StoryPlayerState();
}

class _StoryPlayerState extends ConsumerState<StoryPlayer> {
  /// How many lines are shown.
  int _shown = 1;

  /// Which question is on screen (-1 = still reading).
  int _question = -1;
  int? _picked;
  bool _finished = false;
  bool _showSomali = true;
  final _scroll = ScrollController();

  Story get _story => widget.story;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int get _steps => _story.lines.length + _story.questions.length;
  int get _step => _question < 0 ? _shown : _story.lines.length + _question;

  void _pick(StoryQuestion q, int i) {
    setState(() => _picked = i);
    final audio = ref.read(audioProvider);
    i == q.answer ? audio.correct() : audio.wrong();
  }

  void _continue() {
    setState(() {
      if (_question < 0 && _shown < _story.lines.length) {
        _shown++;
      } else if (_question + 1 < _story.questions.length) {
        _question++;
        _picked = null;
      } else {
        _finished = true;
        ref.read(storiesDoneProvider.notifier).markDone(_story.id);
      }
    });
    // Keep the newest line in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_finished) {
      return SoundOnShow(
        sound: Sfx.complete,
        child: Center(
          child: GeeloMessage(
            mood: GeeloMood.cheer,
            title: So.storyDone,
            message: So.storyDoneBody,
            actionLabel: So.backToStories,
            onAction: () => context.pop(),
          ),
        ),
      );
    }
    final asking = _question >= 0;
    final q = asking ? _story.questions[_question] : null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: So.quit,
                icon: Icon(Icons.close_rounded, color: c.muted, size: 30),
                onPressed: () => context.pop(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _step / _steps,
                    minHeight: 14,
                    backgroundColor: c.track,
                    color: c.success,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: asking
                ? _QuestionView(
                    question: q!,
                    picked: _picked,
                    onPick: _picked == null ? (i) => _pick(q, i) : null,
                  )
                : ListView(
                    controller: _scroll,
                    children: [
                      Text(
                        _story.title,
                        style: AppText.title.copyWith(color: c.ink),
                      ),
                      Text(
                        _story.titleSo,
                        style: AppText.body.copyWith(color: c.muted),
                      ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () =>
                              setState(() => _showSomali = !_showSomali),
                          icon: Icon(
                            _showSomali
                                ? Icons.visibility_off_rounded
                                : Icons.visibility_rounded,
                            color: c.primary,
                          ),
                          label: Text(
                            _showSomali ? So.hideSomali : So.showSomali,
                            style: AppText.label.copyWith(color: c.primary),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (var i = 0; i < _shown; i++)
                        _LineBubble(
                          line: _story.lines[i],
                          showSomali: _showSomali,
                          right: _speakerSide(i),
                        ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          TactileButton(
            label: So.continueBtn,
            onPressed: asking && _picked == null ? null : _continue,
          ),
        ],
      ),
    );
  }

  /// The first speaker is on the left, the second on the right.
  bool _speakerSide(int i) {
    final first = _story.lines.first.who;
    return _story.lines[i].who != first;
  }
}

class _LineBubble extends StatelessWidget {
  const _LineBubble({
    required this.line,
    required this.showSomali,
    required this.right,
  });
  final StoryLine line;
  final bool showSomali;
  final bool right;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final avatar = CircleAvatar(
      radius: 20,
      backgroundColor: right ? c.gold : c.primary,
      child: Text(
        line.who.characters.first,
        style: AppText.heading.copyWith(color: right ? c.onGold : c.onPrimary),
      ),
    );
    final bubble = Flexible(
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(line.who, style: AppText.caption.copyWith(color: c.muted)),
            const SizedBox(height: 2),
            Text(line.en, style: AppText.heading.copyWith(color: c.ink)),
            if (showSomali) ...[
              const SizedBox(height: 4),
              Text(line.so, style: AppText.body.copyWith(color: c.muted)),
            ],
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: right
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        children: right
            ? [bubble, const SizedBox(width: 8), avatar]
            : [avatar, const SizedBox(width: 8), bubble],
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    required this.question,
    required this.picked,
    required this.onPick,
  });
  final StoryQuestion question;
  final int? picked;
  final void Function(int)? onPick;

  TileState _state(int i) {
    if (picked == null) return TileState.normal;
    if (i == question.answer) return TileState.correct;
    if (i == picked) return TileState.wrong;
    return TileState.disabled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListView(
      children: [
        QuestionHeader(caption: So.storyQuestion, title: question.question),
        const Align(alignment: Alignment.centerLeft, child: Geelo(size: 80)),
        const SizedBox(height: 16),
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AnswerTile(
              key: ValueKey(i),
              state: _state(i),
              selected: picked == i,
              onTap: onPick == null ? null : () => onPick!(i),
              child: Text(
                question.options[i],
                style: AppText.heading.copyWith(color: c.ink),
              ),
            ),
          ),
      ],
    );
  }
}
