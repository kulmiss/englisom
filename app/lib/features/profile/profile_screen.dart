import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_avatar.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/tab_page.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import 'quests_card.dart';

/// Account: name and daily goal, stats, today's quests, this week's points
/// and progress in the level.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = ref.watch(progressProvider);
    final now = DateTime.now();
    final plus = p.isPlusAt(now);
    final joined = p.joinedAt;
    final level = ref.watch(levelProvider).value;

    return TabPage(
      title: So.tabProfile,
      picture: 'assets/pictures/house.webp',
      action: IconButton(
        tooltip: So.settings,
        onPressed: () => context.push('/settings'),
        style: IconButton.styleFrom(
          backgroundColor: c.surface,
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: c.border),
          ),
        ),
        icon: Icon(Icons.settings_outlined, color: c.muted),
      ),
      children: [
        HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Semantics(
                    button: true,
                    label: So.pickAvatar,
                    child: GestureDetector(
                      onTap: () => _pickAvatar(context, ref, p.avatar),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          GeeloAvatar(index: p.avatar, size: 72),
                          if (plus)
                            Positioned(
                              right: -6,
                              bottom: -6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: c.gold,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: c.primary,
                                    width: 2,
                                  ),
                                ),
                                child: Text(
                                  'PLUS',
                                  style: AppText.caption.copyWith(
                                    color: c.onGold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _editName(context, ref, p.name),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: AppText.title.copyWith(color: c.onPrimary),
                          ),
                          if (joined != null)
                            Text(
                              '${So.joined} ${So.months[joined.month - 1]} ${joined.year}',
                              style: AppText.label.copyWith(color: c.onPrimary),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              HeroProgress(
                label: So.dailyGoal,
                value: p.todayPoints,
                total: p.dailyGoal,
                unit: So.pointsShort,
              ),
            ],
          ),
        ),
        if (plus) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: c.navy,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(Icons.workspace_premium_rounded, color: c.gold),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${p.plusDaysLeft(now)} ${So.plusDaysLeft}',
                    style: AppText.label.copyWith(color: c.gold),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.local_fire_department_rounded,
                color: c.gold,
                value: '${p.streak}',
                label: So.streakLabel,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                icon: Icons.star_rounded,
                color: c.primary,
                value: '${p.points}',
                label: So.pointsLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.menu_book_rounded,
                color: c.success,
                value: '${p.learnedWords.length}',
                label: So.wordsLearnedLabel,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                icon: Icons.check_rounded,
                color: c.red,
                value: '${p.completed.length}',
                label: So.lessonsLabel,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const QuestsCard(),
        const SizedBox(height: 12),
        _WeekChart(points: p.weekPoints, today: now),
        if (level != null) ...[
          const SizedBox(height: 12),
          _LevelCard(level: level, progress: p),
        ],
      ],
    );
  }

  void _pickAvatar(BuildContext context, WidgetRef ref, int current) {
    final c = context.colors;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        // Scrolls instead of overflowing on small phones with big text.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                So.pickAvatar,
                style: AppText.heading.copyWith(color: c.ink),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (var i = 0; i < GeeloAvatar.colors.length; i++)
                    GestureDetector(
                      onTap: () {
                        ref.read(progressProvider.notifier).setAvatar(i);
                        Navigator.of(sheet).pop();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: i == current
                                ? c.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: GeeloAvatar(index: i, size: 72),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editName(BuildContext context, WidgetRef ref, String name) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _NameSheet(name: name),
    );
  }
}

/// Changes the learner's name. It owns its text box, so the box is only
/// thrown away after the sheet has fully closed.
class _NameSheet extends ConsumerStatefulWidget {
  const _NameSheet({required this.name});
  final String name;

  @override
  ConsumerState<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends ConsumerState<_NameSheet> {
  late final _text = TextEditingController(text: widget.name);
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Scrolls when the keyboard and big text leave too little room.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        24,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(So.editName, style: AppText.heading.copyWith(color: c.ink)),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            maxLength: 40,
            style: AppText.heading.copyWith(color: c.ink),
            decoration: InputDecoration(errorText: _error),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
          const SizedBox(height: 12),
          TactileButton(
            label: So.save,
            onPressed: () {
              if (_text.text.trim().length < ProgressNotifier.minNameLength) {
                setState(() => _error = So.nameTooShort);
                return;
              }
              ref.read(progressProvider.notifier).setName(_text.text);
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: SectionCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: AppText.heading.copyWith(color: c.ink)),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.label.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How far the learner is in the level: lessons done out of all lessons.
class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level, required this.progress});
  final Level level;
  final UserProgress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final states = lessonStates(level, progress).values;
    final done = states.where((s) => s == LessonState.done).length;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(
                So.level1,
                style: AppText.heading.copyWith(color: c.ink, fontSize: 17),
              ),
              Text(
                '$done/${states.length} ${So.lessonsLabel}',
                style: AppText.label.copyWith(color: c.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: states.isEmpty ? 0 : done / states.length,
              minHeight: 10,
              color: c.success,
              backgroundColor: c.track,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.points, required this.today});
  final List<int> points;
  final DateTime today;

  /// Dart weekday (1 = Monday) to the short Somali day name.
  static const _dayIndex = {1: 2, 2: 3, 3: 4, 4: 5, 5: 6, 6: 0, 7: 1};

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = points.fold<int>(0, (a, b) => a + b);
    final most = points.fold<int>(1, (a, b) => b > a ? b : a);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${So.thisWeek} · $total ${So.pointsShort}',
            style: AppText.heading.copyWith(color: c.ink, fontSize: 17),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < points.length; i++)
                Expanded(
                  child: Semantics(
                    label: '${points[i]}',
                    child: Column(
                      children: [
                        // The box keeps its size, so only the bar moves.
                        SizedBox(
                          height: total == 0 ? 4 : 84,
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: GrowTo(
                              value: 4 + 80 * points[i] / most,
                              builder: (height) => Container(
                                height: height,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: i == points.length - 1
                                      ? c.primary
                                      : c.primarySoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          child: Text(
                            So.weekDays[_dayIndex[today
                                .subtract(Duration(days: points.length - 1 - i))
                                .weekday]!],
                            style: AppText.label.copyWith(color: c.muted),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
