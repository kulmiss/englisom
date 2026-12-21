import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/stats_bar.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/sync.dart';
import 'path_node.dart';
import 'placement_card.dart';
import 'quests_card.dart';
import 'unit_banner.dart';

/// Home: the game-style lesson path.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelProvider);
    final p = ref.watch(progressProvider);
    final now = DateTime.now();

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          StatsBar(
            streak: p.streak,
            points: p.points,
            hearts: p.hearts,
            unlimitedHearts: p.isPlusAt(now),
          ),
          // Fixed under the stats, so it stays in view while the path scrolls.
          const QuestsCard(),
          const PlacementCard(),
          Expanded(
            child: RefreshIndicator(
              color: context.colors.primary,
              onRefresh: () async {
                await ref.read(syncProvider.notifier).sync();
                ref.read(progressProvider.notifier).refillHearts();
                ref.invalidate(levelProvider);
                await ref.read(levelProvider.future);
              },
              child: level.when(
                data: (l) => _PathList(level: l, progress: p),
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => ListView(
                  children: [
                    GeeloMessage(
                      title: So.errorTitle,
                      message: So.errorBody,
                      actionLabel: So.tryAgain,
                      onAction: () => ref.invalidate(levelProvider),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PathList extends StatefulWidget {
  const _PathList({required this.level, required this.progress});

  final Level level;
  final UserProgress progress;

  @override
  State<_PathList> createState() => _PathListState();
}

class _PathListState extends State<_PathList> {
  final _currentKey = GlobalKey();
  bool _scrolled = false;

  Level get level => widget.level;
  UserProgress get progress => widget.progress;

  @override
  void initState() {
    super.initState();
    // Show the current lesson when home opens.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (_scrolled || ctx == null || !ctx.mounted) return;
      _scrolled = true;
      Scrollable.ensureVisible(ctx, alignment: 0.5);
    });
  }

  /// Side-to-side offsets that make the path zigzag.
  static const _wave = [0.0, -60.0, -90.0, -60.0, 0.0, 60.0, 90.0, 60.0];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final states = lessonStates(level, progress, now);
    final rows = <Widget>[];

    for (final unit in level.units) {
      rows.add(const SizedBox(height: 12));
      rows.add(
        UnitBanner(
          unit: unit,
          onGuide: unit.grammarTip == null
              ? null
              : () => _showSheet(
                  context,
                  title: So.grammarTip,
                  body: unit.grammarTip!,
                ),
        ),
      );
      rows.add(const SizedBox(height: 20));

      var i = 0;
      for (final lesson in unit.lessons) {
        final state = states[lesson.id]!;
        final dx = _wave[i % _wave.length];
        final kind = switch (state) {
          LessonState.done => NodeKind.done,
          LessonState.current => NodeKind.current,
          LessonState.locked => NodeKind.locked,
        };
        final current = state == LessonState.current;
        rows.add(
          _NodeRow(
            key: current ? _currentKey : null,
            dx: dx,
            height: current ? 190 : 100,
            showGeelo: current,
            child: PathNode(
              key: ValueKey('lesson-${lesson.id}'),
              kind: kind,
              bubble: current ? So.start : null,
              semanticLabel: '${lesson.title}, ${_stateLabel(state)}',
              onTap: () => _onLessonTap(context, lesson, state, now),
            ),
          ),
        );
        i++;
      }

      // Reward chest at the end of each unit.
      final unitDone = unit.lessons.every(
        (l) => states[l.id] == LessonState.done,
      );
      rows.add(
        _NodeRow(
          dx: _wave[i % _wave.length],
          height: 100,
          child: PathNode(
            kind: unitDone ? NodeKind.chestOpen : NodeKind.chest,
            semanticLabel: So.chest,
            onTap: () =>
                _showSheet(context, title: So.chest, body: So.chestHint),
          ),
        ),
      );
    }
    rows.add(const SizedBox(height: 32));

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: rows,
    );
  }

  String _stateLabel(LessonState s) => switch (s) {
    LessonState.done => 'waa la dhammeeyay',
    LessonState.current => So.start,
    LessonState.locked => 'waa xiran yahay',
  };

  void _onLessonTap(
    BuildContext context,
    Lesson lesson,
    LessonState state,
    DateTime now,
  ) {
    // Plus first: a free learner should see "Plus needed", not "locked"
    // or "not downloaded" (Plus-only lessons are never sent to them).
    if (lesson.isPremium && !progress.isPlusAt(now)) {
      _showSheet(context, title: So.premiumLesson, body: So.premiumLessonHint);
      return;
    }
    if (state == LessonState.locked) {
      _showSheet(context, title: So.locked, body: So.lockedHint);
      return;
    }
    if (!lesson.isDownloaded) {
      _showSheet(context, title: So.notDownloaded, body: So.notDownloadedBody);
      return;
    }
    // No hearts: a new lesson cannot start (practice still can).
    if (progress.hearts == 0 && !progress.isPlusAt(now)) {
      context.push('/out-of-hearts');
      return;
    }
    _showSheet(
      context,
      title: lesson.title,
      body: '${lesson.items.length} ${So.words}',
      action: So.start,
      onAction: () => context.push('/lesson/${lesson.id}'),
    );
  }
}

/// One row of the path, with the node moved left or right.
class _NodeRow extends StatelessWidget {
  const _NodeRow({
    super.key,
    required this.dx,
    required this.height,
    required this.child,
    this.showGeelo = false,
  });

  final double dx;
  final double height;
  final Widget child;
  final bool showGeelo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (showGeelo)
            Positioned(
              bottom: 0,
              left: dx <= 0 ? null : 12,
              right: dx <= 0 ? 12 : null,
              child: const Geelo(size: 130),
            ),
          Transform.translate(offset: Offset(dx, 0), child: child),
        ],
      ),
    );
  }
}

void _showSheet(
  BuildContext context, {
  required String title,
  required String body,
  String? action,
  VoidCallback? onAction,
}) {
  final c = context.colors;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: AppText.heading.copyWith(color: c.ink)),
            const SizedBox(height: 8),
            Text(body, style: AppText.body.copyWith(color: c.muted)),
            const SizedBox(height: 24),
            TactileButton(
              label: action ?? So.ok,
              style: action == null
                  ? TactileStyle.secondary
                  : TactileStyle.primary,
              onPressed: () {
                Navigator.of(sheet).pop();
                onAction?.call();
              },
            ),
          ],
        ),
      ),
    ),
  );
}
