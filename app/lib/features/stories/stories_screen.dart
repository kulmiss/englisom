import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_message.dart';
import 'story_data.dart';

/// The list of stories. Each one opens after the one before it.
class StoriesScreen extends ConsumerWidget {
  const StoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final done = ref.watch(storiesDoneProvider);
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        elevation: 0,
        title: Text(So.stories, style: AppText.heading.copyWith(color: c.ink)),
      ),
      body: ref
          .watch(storiesProvider)
          .when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const Center(
              child: GeeloMessage(title: So.errorTitle, message: So.errorBody),
            ),
            data: (stories) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              itemCount: stories.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final s = stories[i];
                final open = storyIsOpen(stories, done, i);
                return StoryTile(
                  number: i + 1,
                  story: s,
                  done: done.contains(s.id),
                  open: open,
                  onTap: open ? () => context.push('/story/${s.id}') : null,
                );
              },
            ),
          ),
    );
  }
}

class StoryTile extends StatelessWidget {
  const StoryTile({
    super.key,
    required this.number,
    required this.story,
    required this.done,
    required this.open,
    this.onTap,
  });
  final int number;
  final Story story;
  final bool done;
  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final badgeColor = done ? c.success : (open ? c.primary : c.track);
    return Semantics(
      button: open,
      label: open ? null : So.storyLocked,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: done
                      ? Icon(Icons.check_rounded, color: c.onPrimary, size: 30)
                      : open
                      ? Text(
                          '$number',
                          style: AppText.heading.copyWith(color: c.onPrimary),
                        )
                      : Icon(Icons.lock_rounded, color: c.muted),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.title,
                        style: AppText.heading.copyWith(
                          color: open ? c.ink : c.muted,
                        ),
                      ),
                      Text(
                        story.titleSo,
                        style: AppText.body.copyWith(
                          color: c.muted,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
