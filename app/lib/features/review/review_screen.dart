import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/mistakes.dart';
import '../../data/progress.dart';
import '../lesson/lesson_controller.dart';
import '../stories/story_data.dart';
import '../words/strength_bars.dart';
import '../words/word_tile.dart';

/// Daily review: learned words that are due, weakest first.
class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = ref.watch(levelProvider);
    final level = course.value;
    final p = ref.watch(progressProvider);
    if (level == null) {
      // No course (first start without internet): offer a retry, not an
      // endless spinner.
      return Center(
        child: course.hasError
            ? GeeloMessage(
                title: So.errorTitle,
                message: So.errorBody,
                actionLabel: So.tryAgain,
                onAction: () => ref.invalidate(levelProvider),
              )
            : const CircularProgressIndicator(),
      );
    }
    final words = buildReviewLesson(level, p, DateTime.now()).items;
    final count = dueWordCount(level, p, DateTime.now());
    final mistakes = buildMistakesLesson(
      level,
      ref.watch(mistakesProvider),
    ).items.length;

    return TabPage(
      title: So.tabReview,
      picture: 'assets/pictures/school.webp',
      itemCount: words.length,
      itemBuilder: (_, i) => WordTile(
        item: words[i],
        trailing: StrengthBars(strength: p.strengthOf(words[i].id)),
      ),
      children: [
        HeroCard(
          child: words.isEmpty
              ? const _NothingDue()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    HeroNumber(value: count, label: So.reviewReady),
                    const SizedBox(height: 14),
                    TactileButton(
                      label: So.startReview,
                      style: TactileStyle.gold,
                      onPressed: () => context.push('/lesson/$reviewLessonId'),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        if (mistakes > 0) ...[
          MistakesCard(count: mistakes),
          const SizedBox(height: 12),
        ],
        const StoriesCard(),
        if (words.isNotEmpty) SectionLabel(So.wordsToReview),
      ],
    );
  }
}

/// Shown in the colored card when no word is due today.
class _NothingDue extends StatelessWidget {
  const _NothingDue();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        const Geelo(size: 84, mood: GeeloMood.cheer),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                So.reviewNone,
                style: AppText.stat.copyWith(color: c.onPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                So.reviewNoneBody,
                style: AppText.label.copyWith(color: c.onPrimary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens the stories list, and shows how many are read.
class StoriesCard extends ConsumerWidget {
  const StoriesCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final stories = ref.watch(storiesProvider).value;
    final done = ref.watch(storiesDoneProvider).length;
    return PracticeCard(
      icon: Icons.menu_book_rounded,
      iconColor: c.primary,
      iconBg: c.primarySoft,
      title: stories == null
          ? So.stories
          : '${So.stories} · $done/${stories.length}',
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
              border: Border.all(color: c.border),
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
