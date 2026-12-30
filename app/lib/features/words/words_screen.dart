import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/sync.dart';
import 'strength_bars.dart';
import 'word_tile.dart';

/// Words tab: learned words and starred words, with a filter.
class WordsScreen extends ConsumerStatefulWidget {
  const WordsScreen({super.key});

  @override
  ConsumerState<WordsScreen> createState() => _WordsScreenState();
}

class _WordsScreenState extends ConsumerState<WordsScreen> {
  bool _starredOnly = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final level = ref.watch(levelProvider).value;
    final p = ref.watch(progressProvider);
    final all = <WordItem>[
      if (level != null)
        for (final u in level.units)
          for (final l in u.lessons)
            for (final w in l.items)
              if (p.learnedWords.contains(w.id) ||
                  p.starredWords.contains(w.id))
                w,
    ];
    // Only starred words that are still in the course (the list shows no
    // others, so the number must not count them either).
    final starred = all.where((w) => p.starredWords.contains(w.id)).toList();
    final words = _starredOnly ? starred : all;

    // Only words in this level count, so the bar never goes past the
    // total (for example when Plus ends and Plus words leave the level).
    final levelWords = {
      if (level != null)
        for (final u in level.units)
          for (final l in u.lessons)
            for (final w in l.items) w.id,
    };
    final learnedInLevel = levelWords.where(p.learnedWords.contains).length;

    return TabPage(
      title: So.tabWords,
      picture: 'assets/pictures/garden.webp',
      itemCount: words.length,
      itemBuilder: (_, i) {
        final w = words[i];
        final star = p.starredWords.contains(w.id);
        return WordTile(
          key: ValueKey('word-${w.id}'),
          item: w,
          onTap: () => _showWord(context, w),
          trailing: IconButton(
            tooltip: So.starred,
            onPressed: () =>
                ref.read(progressProvider.notifier).toggleStar(w.id),
            icon: Icon(
              star ? Icons.star_rounded : Icons.star_border_rounded,
              color: star ? c.gold : c.muted,
              size: 28,
            ),
          ),
        );
      },
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroNumber(
                value: p.learnedWords.length,
                label: So.wordsLearnedLabel,
              ),
              if (levelWords.isNotEmpty) ...[
                const SizedBox(height: 10),
                HeroProgress(
                  label: So.level1,
                  value: learnedInLevel,
                  total: levelWords.length,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _StrengthCard(progress: p),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _FilterChip(
              label: '${So.all} · ${all.length}',
              selected: !_starredOnly,
              onTap: () => setState(() => _starredOnly = false),
            ),
            _FilterChip(
              label: '${So.starred} · ${starred.length}',
              icon: Icons.star_rounded,
              selected: _starredOnly,
              onTap: () => setState(() => _starredOnly = true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (words.isEmpty)
          GeeloMessage(
            title: _starredOnly ? So.starredEmpty : So.wordsEmpty,
            message: _starredOnly ? So.starredEmptyBody : So.wordsEmptyBody,
          ),
      ],
    );
  }

  void _showWord(BuildContext context, WordItem w) {
    final c = context.colors;
    final audio = ref.read(audioProvider);
    showModalBottomSheet<void>(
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      w.english,
                      style: AppText.title.copyWith(color: c.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: So.listen,
                    onPressed: () => audio.speakWord(w),
                    icon: Icon(Icons.volume_up_rounded, color: c.primary),
                  ),
                ],
              ),
              Text(w.somali, style: AppText.heading.copyWith(color: c.primary)),
              if (w.pronunciation != null)
                Text(
                  '/${w.pronunciation}/',
                  style: AppText.body.copyWith(color: c.muted),
                ),
              if (w.example != null) ...[
                const SizedBox(height: 16),
                Text(
                  So.example.toUpperCase(),
                  style: AppText.caption.copyWith(color: c.muted),
                ),
                const SizedBox(height: 4),
                // Tap to hear the sentence.
                Semantics(
                  button: true,
                  label: '${So.listen}: ${w.example}',
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () =>
                        audio.speak(w.example!, url: w.exampleAudioUrl),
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
                          TextSpan(text: ' ${w.example}'),
                        ],
                      ),
                      style: AppText.body.copyWith(color: c.ink),
                    ),
                  ),
                ),
                if (w.exampleSomali != null)
                  Text(
                    w.exampleSomali!,
                    style: AppText.body.copyWith(color: c.muted),
                  ),
              ],
              const SizedBox(height: 24),
              TactileButton(
                label: So.ok,
                style: TactileStyle.secondary,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
              TextButton.icon(
                onPressed: () {
                  Navigator.of(sheet).pop();
                  // Goes to the admin inbox (sent when online).
                  ref
                      .read(syncProvider.notifier)
                      .recordCall('POST', '/items/${w.id}/report', {});
                  ref.read(syncProvider.notifier).sync();
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(So.reportSent)));
                },
                icon: Icon(Icons.flag_outlined, color: c.muted, size: 18),
                label: Text(
                  So.reportError,
                  style: AppText.label.copyWith(color: c.muted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How many learned words are strong, medium and weak.
class _StrengthCard extends StatelessWidget {
  const _StrengthCard({required this.progress});
  final UserProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final counts = [0, 0, 0];
    for (final id in progress.learnedWords) {
      counts[StrengthBars.barsFor(progress.strengthOf(id)) - 1]++;
    }
    return SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          for (final (bars, label) in [
            (3, So.strongWords),
            (2, So.mediumWords),
            (1, So.weakWords),
          ])
            Expanded(
              child: Semantics(
                label: '$label: ${counts[bars - 1]}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    FittedBox(
                      child: Row(
                        children: [
                          Text(
                            '${counts[bars - 1]}',
                            style: AppText.heading.copyWith(color: c.ink),
                          ),
                          const SizedBox(width: 6),
                          StrengthBars.filled(bars),
                        ],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.label.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          // At least 48 high (the smallest easy tap), taller for big text.
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: selected ? c.primary : c.gold),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: selected ? c.primary : c.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
