import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_avatar.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/progress.dart';

/// Profile: avatar, name, Plus badge, stats and this week's points.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = ref.watch(progressProvider);
    final now = DateTime.now();
    final plus = p.isPlusAt(now);
    final joined = p.joinedAt;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
                              border: Border.all(color: c.bg, width: 2),
                            ),
                            child: Text(
                              'PLUS',
                              style: AppText.caption.copyWith(color: c.onGold),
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
                      Text(p.name, style: AppText.title.copyWith(color: c.ink)),
                      Text(
                        [
                          So.level1,
                          if (joined != null)
                            '${So.joined} ${So.months[joined.month - 1]} ${joined.year}',
                        ].join(' · '),
                        style: AppText.label.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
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
            ],
          ),
          if (plus) ...[
            const SizedBox(height: 16),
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
          const SizedBox(height: 20),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 2,
            children: [
              _Stat(
                icon: Icons.local_fire_department_rounded,
                color: c.gold,
                value: '${p.streak}',
                label: So.streakLabel,
              ),
              _Stat(
                icon: Icons.star_rounded,
                color: c.primary,
                value: '${p.points}',
                label: So.pointsLabel,
              ),
              _Stat(
                icon: Icons.menu_book_rounded,
                color: c.success,
                value: '${p.learnedWords.length}',
                label: So.wordsLearnedLabel,
              ),
              _Stat(
                icon: Icons.check_rounded,
                color: c.red,
                value: '${p.completed.length}',
                label: So.lessonsLabel,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _WeekChart(points: p.weekPoints, today: now),
        ],
      ),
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
        child: Padding(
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
    final c = context.colors;
    final text = TextEditingController(text: name);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          20 + MediaQuery.viewInsetsOf(sheet).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(So.editName, style: AppText.heading.copyWith(color: c.ink)),
            const SizedBox(height: 12),
            TextField(
              controller: text,
              autofocus: true,
              maxLength: 40,
              style: AppText.heading.copyWith(color: c.ink),
            ),
            const SizedBox(height: 12),
            TactileButton(
              label: So.save,
              onPressed: () {
                ref.read(progressProvider.notifier).setName(text.text);
                Navigator.of(sheet).pop();
              },
            ),
          ],
        ),
      ),
    ).whenComplete(text.dispose);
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border),
        ),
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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${So.thisWeek} · $total ${So.pointsShort}',
            style: AppText.heading.copyWith(color: c.ink, fontSize: 17),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < points.length; i++)
                  Expanded(
                    child: Semantics(
                      label: '${points[i]}',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            height: 4 + 80 * points[i] / most,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              color: i == points.length - 1
                                  ? c.primary
                                  : c.primarySoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            So.weekDays[_dayIndex[today
                                .subtract(Duration(days: points.length - 1 - i))
                                .weekday]!],
                            style: AppText.label.copyWith(color: c.muted),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
