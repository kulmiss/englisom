import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo_message.dart';
import '../../core/widgets/landscape.dart';
import '../../core/widgets/stats_bar.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/content_repository.dart';
import '../../data/models.dart';
import '../../data/progress.dart';
import '../../data/sync.dart';
import '../lesson/lesson_controller.dart';
import 'map_layout.dart';
import 'next_lesson_card.dart';
import 'placement_card.dart';
import 'unit_map.dart';

/// Home: a journey map. The learner climbs a road from unit to unit, with
/// the next lesson in a card at the bottom.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(levelProvider);
    final p = ref.watch(progressProvider);
    final now = DateTime.now();

    return ColoredBox(
      color: context.colors.bg,
      child: Column(
        children: [
          Container(
            height: MediaQuery.paddingOf(context).top,
            color: SceneColors.of(context).sky,
          ),
          PageScene(
            picture: 'assets/pictures/city.webp',
            child: StatsBar(
              streak: p.streak,
              points: p.points,
              hearts: p.hearts,
              unlimitedHearts: p.isPlusAt(now),
            ),
          ),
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
                data: (l) => _JourneyMap(level: l, progress: p),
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

class _JourneyMap extends StatefulWidget {
  const _JourneyMap({required this.level, required this.progress});

  final Level level;
  final UserProgress progress;

  @override
  State<_JourneyMap> createState() => _JourneyMapState();
}

class _JourneyMapState extends State<_JourneyMap> {
  /// Room for the card at the bottom.
  static const _cardSpace = 104.0;

  ScrollController? _scroll;
  int? _shownLesson;

  Level get level => widget.level;
  UserProgress get progress => widget.progress;

  @override
  void dispose() {
    _scroll?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final states = lessonStates(level, progress, DateTime.now());
    Lesson? next;
    for (final unit in level.units) {
      for (final lesson in unit.lessons) {
        if (states[lesson.id] == LessonState.current) next = lesson;
      }
    }

    return LayoutBuilder(
      builder: (context, box) {
        // Unit 1 is at the bottom and the learner climbs up from there.
        final units = level.units.reversed.toList();
        final layouts = [
          for (final unit in units)
            MapLayout(
              width: box.maxWidth,
              lessons: unit.lessons.length,
              current: _currentStop(unit, states),
              bottomSpace: unit == units.last ? _cardSpace + 32 : 0,
            ),
        ];
        _follow(units, layouts, next, box.maxHeight);

        return Stack(
          children: [
            // Every height is known, so far units are not built or drawn.
            ListView.builder(
              controller: _scroll,
              padding: EdgeInsets.zero,
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              itemCount: units.length,
              itemExtentBuilder: (i, _) =>
                  i < layouts.length ? layouts[i].height : null,
              itemBuilder: (context, i) {
                final unit = units[i];
                return UnitMap(
                  unit: unit,
                  layout: layouts[i],
                  states: states,
                  onLesson: (l, s) => _onLessonTap(context, l, s),
                  onChest: () => _onChest(context, unit, states),
                  onGuide: unit.grammarTip == null
                      ? null
                      : () => _showSheet(
                          context,
                          title: So.grammarTip,
                          body: unit.grammarTip!,
                        ),
                );
              },
            ),
            if (next != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: NextLessonCard(
                  lesson: next,
                  onStart: () => _onLessonTap(
                    context,
                    next!,
                    LessonState.current,
                    startNow: true,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  /// The chest opens the unit test, if the admin made one. It is for the
  /// unit the learner is in, and for finished ones.
  void _onChest(BuildContext context, Unit unit, Map<int, LessonState> states) {
    final open = unit.lessons.any((l) => states[l.id] != LessonState.locked);
    final free =
        progress.isPlusAt(DateTime.now()) ||
        unit.lessons.any((l) => !l.isPremium);
    if (unit.test.isEmpty || !open || !free) {
      _showSheet(context, title: So.chest, body: So.chestHint);
      return;
    }
    _showSheet(
      context,
      title: So.unitTest,
      body: So.unitTestIntro(unit.test.length, unit.passMark),
      action: So.start,
      onAction: () => context.push('/lesson/${unitTestLessonId(unit.id)}'),
    );
  }

  int? _currentStop(Unit unit, Map<int, LessonState> states) {
    final i = unit.lessons.indexWhere(
      (l) => states[l.id] == LessonState.current,
    );
    return i < 0 ? null : i;
  }

  /// Opens the map at the current lesson, and moves there again when the
  /// learner finishes it.
  void _follow(
    List<Unit> units,
    List<MapLayout> layouts,
    Lesson? next,
    double viewHeight,
  ) {
    final moved = _shownLesson != next?.id;
    _shownLesson = next?.id;
    if (_scroll != null && !moved) return;

    final target = _offsetFor(layouts, viewHeight);
    final scroll = _scroll;
    if (scroll == null) {
      _scroll = ScrollController(initialScrollOffset: target);
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !scroll.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        scroll.jumpTo(target);
      } else {
        scroll.animateTo(
          target,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  double _offsetFor(List<MapLayout> layouts, double viewHeight) {
    final visible = viewHeight - _cardSpace;
    var top = 0.0, target = 0.0, total = 0.0;
    for (final l in layouts) {
      if (l.current != null) top = total;
      total += l.height;
    }
    for (final l in layouts) {
      if (l.current == null) continue;
      final y = l.centers[l.current!].dy;
      // Show the whole unit from its name down if the lesson fits.
      target = y + 104 <= visible ? top : top + y - visible * 0.5;
    }
    final max = total - viewHeight;
    return target.clamp(0.0, max < 0 ? 0.0 : max);
  }

  void _onLessonTap(
    BuildContext context,
    Lesson lesson,
    LessonState state, {
    bool startNow = false,
  }) {
    final now = DateTime.now();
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
    if (startNow) {
      context.push('/lesson/${lesson.id}');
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
