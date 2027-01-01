import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/pictures.dart';
import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/motion.dart';
import '../../data/app_prefs.dart';
import '../../data/models.dart';
import 'engine.dart';
import 'widgets.dart';

/// Result of checking an answer.
typedef Checked = ({bool ok, bool typo});

/// The screen asks the exercise "is the answer right?" with this.
/// Null = nothing picked yet (HUBI stays grey).
typedef OnPending = void Function(Checked Function()? check);

/// Caption + title shown at the top of every question.
class QuestionHeader extends StatelessWidget {
  const QuestionHeader({super.key, required this.caption, required this.title});
  final String caption;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          caption.toUpperCase(),
          style: AppText.label.copyWith(color: c.primary),
        ),
        const SizedBox(height: 8),
        Text(title, style: AppText.title.copyWith(color: c.ink)),
        const SizedBox(height: 20),
      ],
    );
  }
}

/// New word card: picture, English, Somali, audio and an example.
class IntroView extends ConsumerStatefulWidget {
  const IntroView({super.key, required this.item, required this.unitTitle});
  final WordItem item;
  final String unitTitle;

  @override
  ConsumerState<IntroView> createState() => _IntroViewState();
}

class _IntroViewState extends ConsumerState<IntroView> {
  @override
  void initState() {
    super.initState();
    // Say the new word once, unless the learner turned this off.
    if (ref.read(appPrefsProvider).autoplayAudio) {
      ref.read(audioProvider).speakWord(widget.item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final audio = ref.read(audioProvider);
    final item = widget.item;
    final unitTitle = widget.unitTitle;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.border),
        boxShadow: [c.shadow],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (wordPicture(item.english, item.imageUrl) case final picture?)
            WordPicture(
              asset: picture,
              height: 160,
              tint: c.gold.withValues(alpha: .2),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    unitTitle.toUpperCase(),
                    style: AppText.label.copyWith(color: c.primary),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  item.english,
                  textAlign: TextAlign.center,
                  style: AppText.display.copyWith(color: c.ink, fontSize: 40),
                ),
                const SizedBox(height: 4),
                Text(
                  item.somali,
                  textAlign: TextAlign.center,
                  style: AppText.title.copyWith(color: c.primary),
                ),
                if (item.pronunciation != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '/${item.pronunciation}/',
                    style: AppText.body.copyWith(color: c.muted),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  children: [
                    _RoundAction(
                      icon: Icons.volume_up_rounded,
                      label: So.listen,
                      onTap: () => audio.speakWord(item),
                    ),
                    _RoundAction(
                      icon: Icons.slow_motion_video_rounded,
                      label: So.slow,
                      onTap: () => audio.speakWord(item, slow: true),
                    ),
                  ],
                ),
                if (item.example != null) ...[
                  const SizedBox(height: 16),
                  // Tap the sentence to hear it (the admin's recording,
                  // or the phone's voice).
                  Semantics(
                    button: true,
                    label: '${So.listen}: ${item.example}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      onTap: () =>
                          audio.speak(item.example!, url: item.exampleAudioUrl),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Icon(
                                Icons.volume_up_rounded,
                                size: 20,
                                color: c.primary,
                              ),
                            ),
                            TextSpan(text: ' "${item.example}"'),
                          ],
                        ),
                        textAlign: TextAlign.center,
                        style: AppText.body.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                  if (item.exampleSomali != null)
                    Text(
                      item.exampleSomali!,
                      textAlign: TextAlign.center,
                      style: AppText.body.copyWith(color: c.muted),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: c.onPrimary),
              const SizedBox(width: 8),
              // Big text on a small phone: the label wraps, never overflows.
              Flexible(
                child: Text(
                  label,
                  style: AppText.label.copyWith(color: c.onPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Multiple choice (with pictures when the word is a noun).
class ChoiceView extends ConsumerStatefulWidget {
  const ChoiceView({
    super.key,
    required this.ex,
    required this.revealed,
    required this.onPending,
    this.mood = GeeloMood.happy,
  });
  final ChoiceExercise ex;
  final bool revealed;
  final OnPending onPending;

  /// Geelo's face: he reacts to the answer.
  final GeeloMood mood;

  @override
  ConsumerState<ChoiceView> createState() => _ChoiceViewState();
}

class _ChoiceViewState extends ConsumerState<ChoiceView> {
  String? _picked;

  void _pick(String o) {
    setState(() => _picked = o);
    widget.onPending(() => (ok: o == widget.ex.answer, typo: false));
  }

  Color _textColor(String o, AppColors c) {
    if (widget.revealed) {
      if (o == widget.ex.answer) return c.success;
      if (o == _picked) return c.red;
      return c.muted;
    }
    return _picked == o ? c.primary : c.ink;
  }

  TileState _state(String o) {
    if (!widget.revealed) return TileState.normal;
    if (o == widget.ex.answer) return TileState.correct;
    if (o == _picked) return TileState.wrong;
    return TileState.disabled;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ex = widget.ex;
    final audio = ref.read(audioProvider);
    final pictures = ex.withPictures;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          caption: ex.toSomali ? So.newWord : So.practice,
          title: pictures
              ? So.pickPicture
              : ex.quiz != null
              ? So.pickAnswer
              : (ex.toSomali ? So.pickMeaning : So.pickEnglish),
        ),
        Row(
          children: [
            Geelo(size: 96, mood: widget.mood),
            const SizedBox(width: 8),
            Flexible(
              // An admin's question may be written in Somali: the phone's
              // English voice only reads it when it is about a word.
              child: ex.toSomali && (ex.quiz == null || ex.wordId != null)
                  ? SpeakerChip(
                      text: ex.prompt,
                      onTap: () => audio.speakWord(ex.item),
                    )
                  : Text(
                      ex.prompt,
                      style: AppText.title.copyWith(color: c.ink),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (pictures)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.95,
            children: [
              for (final o in ex.options)
                AnswerTile(
                  key: ValueKey(o),
                  selected: _picked == o,
                  state: _state(o),
                  padding: const EdgeInsets.all(10),
                  onTap: widget.revealed ? null : () => _pick(o),
                  child: Column(
                    children: [
                      Expanded(
                        child: WordPicture(
                          asset: ex.pictures[o]!,
                          tint: _picked == o
                              ? c.gold.withValues(alpha: .2)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          o,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          style: AppText.heading.copyWith(
                            color: _textColor(o, c),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          )
        else
          for (final o in ex.options)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AnswerTile(
                key: ValueKey(o),
                selected: _picked == o,
                state: _state(o),
                onTap: widget.revealed ? null : () => _pick(o),
                child: Text(
                  o,
                  style: AppText.heading.copyWith(color: _textColor(o, c)),
                ),
              ),
            ),
      ],
    );
  }
}

/// Type the English word, or build it from letter tiles.
class TypingView extends StatefulWidget {
  const TypingView({
    super.key,
    required this.ex,
    required this.revealed,
    required this.onPending,
    this.mood = GeeloMood.happy,
  });
  final TypingExercise ex;
  final bool revealed;
  final OnPending onPending;

  /// Geelo's face: he reacts to the answer.
  final GeeloMood mood;

  @override
  State<TypingView> createState() => _TypingViewState();
}

class _TypingViewState extends State<TypingView> {
  final _text = TextEditingController();
  bool _bank = false;
  final _used = <int>[];

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _changed() {
    final t = _text.text;
    widget.onPending(
      t.trim().isEmpty
          ? null
          : () => (ok: widget.ex.matches(t), typo: widget.ex.isTypo(t)),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ex = widget.ex;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          caption: So.practice,
          title: ex.quiz != null ? So.typeAnswer : So.typeEnglish,
        ),
        Row(
          children: [
            Geelo(size: 80, mood: widget.mood),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ex.prompt,
                style: AppText.title.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Nudge(
          kind: _nudgeFor(widget.mood),
          child: TextField(
            key: const ValueKey('typing-field'),
            controller: _text,
            readOnly: _bank || widget.revealed,
            autocorrect: false,
            enableSuggestions: false,
            textCapitalization: TextCapitalization.none,
            style: AppText.heading.copyWith(color: c.ink),
            onChanged: (_) => _changed(),
            decoration: InputDecoration(
              hintText: So.typeHint,
              hintStyle: AppText.heading.copyWith(color: c.muted),
              filled: true,
              fillColor: c.surface,
              contentPadding: const EdgeInsets.all(18),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: c.primary, width: 2),
              ),
              suffixIcon: _bank && _used.isNotEmpty && !widget.revealed
                  ? IconButton(
                      tooltip: So.eraseLetter,
                      icon: Icon(Icons.backspace_outlined, color: c.muted),
                      onPressed: () {
                        _used.removeLast();
                        _text.text = _text.text.substring(
                          0,
                          _text.text.length - 1,
                        );
                        _changed();
                      },
                    )
                  : null,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: widget.revealed
                ? null
                : () => setState(() {
                    _bank = !_bank;
                    _used.clear();
                    _text.clear();
                    _changed();
                  }),
            icon: Icon(
              _bank ? Icons.keyboard_rounded : Icons.grid_view_rounded,
              color: c.primary,
            ),
            label: Text(
              _bank ? So.useKeyboard : So.useLetters,
              style: AppText.label.copyWith(color: c.primary),
            ),
          ),
        ),
        if (_bank)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < ex.bank.length; i++)
                SizedBox(
                  width: 52,
                  child: AnswerTile(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    state: _used.contains(i)
                        ? TileState.disabled
                        : TileState.normal,
                    onTap: _used.contains(i) || widget.revealed
                        ? null
                        : () {
                            _used.add(i);
                            _text.text += ex.bank[i];
                            _changed();
                          },
                    child: Text(
                      ex.bank[i],
                      textAlign: TextAlign.center,
                      style: AppText.heading.copyWith(
                        color: _used.contains(i) ? c.border : c.ink,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// Listen and pick the word. Has a "can't listen now" skip.
class ListeningView extends ConsumerStatefulWidget {
  const ListeningView({
    super.key,
    required this.ex,
    required this.revealed,
    required this.onPending,
    required this.onSkip,
  });
  final ListeningExercise ex;
  final bool revealed;
  final OnPending onPending;
  final VoidCallback onSkip;

  @override
  ConsumerState<ListeningView> createState() => _ListeningViewState();
}

class _ListeningViewState extends ConsumerState<ListeningView> {
  String? _picked;

  @override
  void initState() {
    super.initState();
    _say();
  }

  void _say({bool slow = false}) {
    final ex = widget.ex;
    final own = ex.quiz?.audioUrl;
    ref
        .read(audioProvider)
        .speak(
          ex.spoken,
          slow: slow,
          url: own ?? ex.item.audioUrl,
          slowUrl: own == null ? ex.item.audioSlowUrl : null,
        );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ex = widget.ex;
    final prompt = ex.quiz?.prompt ?? '';
    // Never show the word that is being said.
    final showPrompt =
        prompt.isNotEmpty &&
        normalize(prompt) != normalize(ex.spoken) &&
        normalize(prompt) != normalize(ex.answer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(
          caption: So.listen,
          title: showPrompt ? prompt : So.whatDidYouHear,
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _BigSpeaker(
              icon: Icons.volume_up_rounded,
              size: 96,
              label: So.listen,
              onTap: _say,
            ),
            const SizedBox(width: 16),
            _BigSpeaker(
              icon: Icons.slow_motion_video_rounded,
              size: 64,
              label: So.slow,
              onTap: () => _say(slow: true),
            ),
          ],
        ),
        const SizedBox(height: 24),
        for (final o in ex.options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AnswerTile(
              selected: _picked == o,
              state: !widget.revealed
                  ? TileState.normal
                  : o == ex.answer
                  ? TileState.correct
                  : o == _picked
                  ? TileState.wrong
                  : TileState.disabled,
              onTap: widget.revealed
                  ? null
                  : () {
                      setState(() => _picked = o);
                      widget.onPending(() => (ok: o == ex.answer, typo: false));
                    },
              child: Text(
                o,
                style: AppText.heading.copyWith(
                  color: _picked == o ? c.primary : c.ink,
                ),
              ),
            ),
          ),
        if (!widget.revealed)
          Center(
            child: TextButton(
              onPressed: widget.onSkip,
              child: Text(
                So.cantListen.toUpperCase(),
                style: AppText.label.copyWith(color: c.muted),
              ),
            ),
          ),
      ],
    );
  }
}

class _BigSpeaker extends StatelessWidget {
  const _BigSpeaker({
    required this.icon,
    required this.size,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: c.primary,
            borderRadius: BorderRadius.circular(size / 3.5),
            border: Border(bottom: BorderSide(color: c.primaryDeep, width: 4)),
          ),
          child: Icon(icon, color: c.onPrimary, size: size * 0.45),
        ),
      ),
    );
  }
}

/// Build the sentence by tapping word tiles in order.
class SentenceView extends StatefulWidget {
  const SentenceView({
    super.key,
    required this.ex,
    required this.revealed,
    required this.onPending,
    this.mood = GeeloMood.happy,
  });
  final SentenceExercise ex;
  final bool revealed;
  final OnPending onPending;

  /// Geelo's face: he reacts to the answer.
  final GeeloMood mood;

  @override
  State<SentenceView> createState() => _SentenceViewState();
}

class _SentenceViewState extends State<SentenceView> {
  final _order = <int>[];

  void _update() {
    final built = _order.map((i) => widget.ex.tiles[i]).join(' ');
    widget.onPending(
      _order.isEmpty
          ? null
          : () => (
              ok: normalize(built) == normalize(widget.ex.answer),
              typo: false,
            ),
    );
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ex = widget.ex;
    Widget tile(int i, {required bool placed}) => AnswerTile(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      state: !placed && _order.contains(i)
          ? TileState.disabled
          : TileState.normal,
      onTap: widget.revealed
          ? null
          : placed
          ? () {
              _order.remove(i);
              _update();
            }
          : _order.contains(i)
          ? null
          : () {
              _order.add(i);
              _update();
            },
      child: Text(
        ex.tiles[i],
        style: AppText.heading.copyWith(
          color: !placed && _order.contains(i) ? c.border : c.ink,
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(caption: So.practice, title: So.buildSentence),
        Row(
          children: [
            Geelo(size: 80, mood: widget.mood),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                ex.prompt,
                style: AppText.heading.copyWith(color: c.ink),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Nudge(
          kind: _nudgeFor(widget.mood),
          child: Container(
            constraints: const BoxConstraints(minHeight: 120),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: c.border, width: 2),
                top: BorderSide(color: c.border, width: 2),
              ),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [for (final i in _order) tile(i, placed: true)],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < ex.tiles.length; i++) tile(i, placed: false),
          ],
        ),
      ],
    );
  }
}

/// The answer box moves with Geelo: right bounces, wrong shakes.
NudgeKind? _nudgeFor(GeeloMood mood) => switch (mood) {
  GeeloMood.happy => null,
  GeeloMood.cheer => NudgeKind.bounce,
  GeeloMood.sad => NudgeKind.shake,
};

/// Tap an English word, then its Somali meaning.
class MatchingView extends ConsumerStatefulWidget {
  const MatchingView({super.key, required this.ex, required this.onDone});
  final MatchingExercise ex;

  /// Called with the number of wrong pairs.
  final void Function(int mistakes) onDone;

  @override
  ConsumerState<MatchingView> createState() => _MatchingViewState();
}

class _MatchingViewState extends ConsumerState<MatchingView> {
  late final List<WordItem> _left = [...widget.ex.pairs]..shuffle();
  late final List<WordItem> _right = [...widget.ex.pairs]..shuffle();
  final _matched = <int>{};

  /// Pairs that were just found: green for a moment, then grey.
  final _fresh = <int>{};
  int _mistakes = 0;
  int? _pickLeft;
  int? _pickRight;
  int? _wrongLeft;
  int? _wrongRight;

  void _try() {
    if (_pickLeft == null || _pickRight == null) return;
    final audio = ref.read(audioProvider);
    if (_pickLeft == _pickRight) {
      audio.correct();
      final id = _pickLeft!;
      _matched.add(id);
      _fresh.add(id);
      _pickLeft = _pickRight = null;
      final last = _matched.length == widget.ex.pairs.length;
      // The learner sees the last pair pop before the next question.
      Future.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        last ? widget.onDone(_mistakes) : setState(() => _fresh.remove(id));
      });
    } else {
      audio.wrong();
      _mistakes++;
      _wrongLeft = _pickLeft;
      _wrongRight = _pickRight;
      _pickLeft = _pickRight = null;
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) setState(() => _wrongLeft = _wrongRight = null);
      });
    }
  }

  Widget _tile(WordItem w, {required bool left}) {
    final c = context.colors;
    final picked = left ? _pickLeft == w.id : _pickRight == w.id;
    final wrong = left ? _wrongLeft == w.id : _wrongRight == w.id;
    final done = _matched.contains(w.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnswerTile(
        key: ValueKey('${left ? 'en' : 'so'}-${w.id}'),
        selected: picked,
        state: _fresh.contains(w.id)
            ? TileState.correct
            : done
            ? TileState.disabled
            : wrong
            ? TileState.wrong
            : TileState.normal,
        onTap: done
            ? null
            : () => setState(() {
                if (left) {
                  _pickLeft = w.id;
                } else {
                  _pickRight = w.id;
                }
                _try();
              }),
        child: Text(
          left ? w.english : w.somali,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: AppText.body.copyWith(
            fontSize: 16,
            color: _fresh.contains(w.id)
                ? c.success
                : done
                ? c.border
                : (picked ? c.primary : c.ink),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuestionHeader(caption: So.practice, title: So.matchPairs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                children: [for (final w in _left) _tile(w, left: true)],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [for (final w in _right) _tile(w, left: false)],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
