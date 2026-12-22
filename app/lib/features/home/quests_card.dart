import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/quests.dart';

/// A slim row under the next lesson: "Today's quests 1/3". Tapping it opens
/// the list. It stays small so the map is still in view.
class QuestsCard extends ConsumerWidget {
  const QuestsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    ref.watch(questsProvider);
    final day = ref.read(questsProvider.notifier).today;
    final total = day.quests.length;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => _showQuests(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  day.allDone ? Icons.emoji_events_rounded : Icons.flag_rounded,
                  color: c.gold,
                  size: 22,
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    So.questsTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: c.ink),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: day.doneCount / total,
                      minHeight: 8,
                      color: day.allDone ? c.success : c.gold,
                      backgroundColor: c.track,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${day.doneCount}/$total',
                  style: AppText.label.copyWith(color: c.muted),
                ),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showQuests(BuildContext context) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => const SafeArea(child: QuestsList()),
    );
  }
}

/// The full list of today's quests with progress bars.
class QuestsList extends ConsumerWidget {
  const QuestsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    ref.watch(questsProvider);
    final day = ref.read(questsProvider.notifier).today;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(So.questsTitle, style: AppText.heading.copyWith(color: c.ink)),
          const SizedBox(height: 8),
          for (final q in day.quests) _QuestRow(quest: q, day: day),
          const SizedBox(height: 8),
          Text(
            day.allDone
                ? '${So.questsAllDone} ${So.questsTomorrow}'
                : So.questsTomorrow,
            style: AppText.label.copyWith(
              color: day.allDone ? c.success : c.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestRow extends StatelessWidget {
  const _QuestRow({required this.quest, required this.day});
  final Quest quest;
  final QuestDay day;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = day.isDone(quest);
    final value = day.progressOf(quest);
    return Semantics(
      label: '${quest.title}, $value/${quest.target}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle_rounded : Icons.circle_outlined,
              color: done ? c.success : c.track,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quest.title,
                    style: AppText.body.copyWith(color: done ? c.muted : c.ink),
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: value / quest.target,
                      minHeight: 8,
                      color: done ? c.success : c.gold,
                      backgroundColor: c.track,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 44,
              child: Text(
                '$value/${quest.target}',
                textAlign: TextAlign.end,
                style: AppText.label.copyWith(color: c.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
