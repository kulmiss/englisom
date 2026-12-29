import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/tab_page.dart';
import '../../data/quests.dart';

/// Today's quests with progress bars.
class QuestsCard extends ConsumerWidget {
  const QuestsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    ref.watch(questsProvider);
    final day = ref.read(questsProvider.notifier).today;
    return SectionCard(
      child: Column(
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
            PopOnChange(
              value: done,
              child: Icon(
                done ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: done ? c.success : c.track,
                size: 22,
              ),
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
                    child: GrowTo(
                      value: value / quest.target,
                      builder: (v) => LinearProgressIndicator(
                        value: v,
                        minHeight: 8,
                        color: done ? c.success : c.gold,
                        backgroundColor: c.track,
                      ),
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
