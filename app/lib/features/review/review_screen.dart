import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/mistakes.dart';
import '../../data/progress.dart';
import '../lesson/lesson_controller.dart';
import '../words/word_tile.dart';

/// Daily review: learned words that are due, weakest first.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final level = ref.watch(levelProvider).value;
    final p = ref.watch(progressProvider);
    if (level == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final words = buildReviewLesson(level, p, DateTime.now()).items;
    final count = p.dueWords(DateTime.now()).length;
    final mistakes = buildMistakesLesson(
      level,
      ref.watch(mistakesProvider),
    ).items.length;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(So.tabReview, style: AppText.title.copyWith(color: c.ink)),
            const SizedBox(height: 16),
            const StoriesCard(),
            const SizedBox(height: 12),
            if (mistakes > 0) ...[
              MistakesCard(count: mistakes),
              const SizedBox(height: 16),
            ],
            if (words.isEmpty)
              const Expanded(
                child: Center(
                  child: GeeloMessage(
                    mood: GeeloMood.cheer,
                    title: So.reviewNone,
                    message: So.reviewNoneBody,
                  ),
                ),
              )
            else ...[
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                decoration: BoxDecoration(
                  color: c.primary,
                  borderRadius: BorderRadius.circular(22),
                  border: Border(
                    bottom: BorderSide(color: c.primaryDeep, width: 4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: AppText.display.copyWith(
                        color: c.onPrimary,
                        fontSize: 40,
                      ),
                    ),
                    Text(
                      So.reviewReady,
                      style: AppText.body.copyWith(color: c.onPrimary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                So.wordsToReview.toUpperCase(),
                style: AppText.caption.copyWith(color: c.muted),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  itemCount: words.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => WordTile(
                    item: words[i],
                    trailing: StrengthBars(strength: p.strengthOf(words[i].id)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TactileButton(
                label: So.startReview,
                onPressed: () => context.push('/lesson/$reviewLessonId'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Opens the stories list.
class StoriesCard extends StatelessWidget {
  const StoriesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PracticeCard(
      icon: Icons.menu_book_rounded,
      iconColor: c.primary,
      iconBg: c.primarySoft,
      title: So.stories,
      body: So.storiesBody,
      onTap: () => context.push('/stories'),
    );
  }
}

/// "Your mistakes": free practice of the words the learner got wrong.
class MistakesCard extends StatelessWidget {
  const MistakesCard({super.key, required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PracticeCard(
      icon: Icons.replay_rounded,
      iconColor: c.red,
      iconBg: c.redSoft,
      title: So.mistakesTitle,
      body: '$count ${So.mistakesBody}',
      onTap: () => context.push('/lesson/$mistakesLessonId'),
    );
  }
}

/// A tappable card with an icon, a title and one line of text.
class PracticeCard extends StatelessWidget {
  const PracticeCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.body,
    required this.onTap,
  });
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: iconColor, size: 26),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppText.heading.copyWith(color: c.ink),
                      ),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          color: c.muted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 3 small bars: red = weak, gold = OK, green = strong.
class StrengthBars extends StatelessWidget {
  const StrengthBars({super.key, required this.strength});
  final int strength;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final filled = strength <= 2 ? 1 : (strength <= 5 ? 2 : 3);
    final color = filled == 1 ? c.red : (filled == 2 ? c.gold : c.success);
    return Semantics(
      label: '$filled / 3',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              width: 8,
              height: 22,
              margin: const EdgeInsets.only(left: 4),
              decoration: BoxDecoration(
                color: i < filled ? color : c.track,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
