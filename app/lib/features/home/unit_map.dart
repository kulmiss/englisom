import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/pictures.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/landscape.dart';
import '../../data/models.dart';
import '../lesson/widgets.dart';
import 'map_layout.dart';
import 'map_scene.dart';
import 'path_node.dart';
import 'unit_banner.dart';

/// One unit on the journey map: the unit's name at the top, the lessons
/// along the road, and Geelo beside the current lesson.
class UnitMap extends StatelessWidget {
  const UnitMap({
    super.key,
    required this.unit,
    required this.layout,
    required this.states,
    required this.onLesson,
    required this.onChest,
    required this.onGuide,
  });

  final Unit unit;
  final MapLayout layout;
  final Map<int, LessonState> states;
  final void Function(Lesson lesson, LessonState state) onLesson;
  final VoidCallback onChest;
  final VoidCallback? onGuide;

  static const _landmarkSize = 76.0;
  static const _geeloSize = 104.0;

  @override
  Widget build(BuildContext context) {
    final current = layout.current;
    final done = unit.lessons.every((l) => states[l.id] == LessonState.done);
    final m = layout.landmark;

    return SizedBox(
      height: layout.height,
      // Names on the map have little room, so very big phone text is limited.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: MapScenePainter(
                    layout: layout,
                    colors: SceneColors.of(context),
                  ),
                ),
              ),
            ),
            Positioned(
              left: m.dx - _landmarkSize / 2,
              // The pictures have a little empty space under them.
              top: m.dy - _landmarkSize * 0.9,
              width: _landmarkSize,
              height: _landmarkSize,
              child: PictureImage(
                source: pictureFor(landmarkOf(unit))!,
                cacheSize:
                    (_landmarkSize * MediaQuery.devicePixelRatioOf(context))
                        .round(),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: UnitBanner(unit: unit, onGuide: onGuide),
            ),
            if (current != null) _geelo(current),
            // Names first, so they never cover a button.
            for (var i = 0; i < unit.lessons.length; i++)
              // The card at the bottom already names the current lesson.
              if (i != current) _name(context, i, unit.lessons[i]),
            for (var i = 0; i < unit.lessons.length; i++)
              _lessonNode(i, unit.lessons[i]),
            _node(
              layout.stops - 1,
              done ? NodeKind.chestOpen : NodeKind.chest,
              So.chest,
              onChest,
            ),
          ],
        ),
      ),
    );
  }

  Widget _geelo(int stop) {
    // On the other side of the road, looking at the lesson.
    final left = !layout.isLeft(stop);
    return Positioned(
      left: layout.width * (left ? 0.29 : 0.73) - _geeloSize / 2,
      top: layout.centers[stop].dy - _geeloSize / 2,
      child: IgnorePointer(
        child: Transform.flip(
          flipX: !left,
          child: const Geelo(size: _geeloSize),
        ),
      ),
    );
  }

  Widget _lessonNode(int stop, Lesson lesson) {
    final state = states[lesson.id]!;
    return _node(
      stop,
      switch (state) {
        LessonState.done => NodeKind.done,
        LessonState.current => NodeKind.current,
        LessonState.locked => NodeKind.locked,
      },
      '${lesson.title}, ${_stateLabel(state)}',
      () => onLesson(lesson, state),
      key: ValueKey('lesson-${lesson.id}'),
    );
  }

  Widget _node(
    int stop,
    NodeKind kind,
    String label,
    VoidCallback onTap, {
    Key? key,
  }) {
    final c = layout.centers[stop];
    final outer = PathNode.outerSize(kind, layout.sizeOf(stop));
    return Positioned(
      left: c.dx - outer / 2,
      top: c.dy - outer / 2,
      child: PathNode(
        key: key,
        kind: kind,
        size: layout.sizeOf(stop),
        semanticLabel: label,
        onTap: onTap,
      ),
    );
  }

  Widget _name(BuildContext context, int stop, Lesson lesson) {
    final colors = context.colors;
    final locked = states[lesson.id] == LessonState.locked;
    // Beside the button, towards the middle of the map.
    final c = layout.centers[stop];
    final gap = layout.sizeOf(stop) / 2 + 8;
    final left = layout.isLeft(stop);
    return Positioned(
      left: left ? c.dx + gap : 12,
      right: left ? 12 : layout.width - c.dx + gap,
      top: c.dy - 40,
      height: 84,
      child: Align(
        alignment: left ? Alignment.centerLeft : Alignment.centerRight,
        // The button already says the name to screen readers.
        child: ExcludeSemantics(
          child: Text(
            lesson.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: left ? TextAlign.left : TextAlign.right,
            style: AppText.label.copyWith(
              color: locked ? colors.muted : colors.ink,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }

  String _stateLabel(LessonState s) => switch (s) {
    LessonState.done => 'waa la dhammeeyay',
    LessonState.current => So.start,
    LessonState.locked => 'waa xiran yahay',
  };
}

/// The building at the end of the unit's road: one that the unit teaches
/// (a hospital in the health unit), or else they take turns.
String landmarkOf(Unit unit) {
  const buildings = ['hospital', 'shop', 'mosque', 'market', 'school', 'house'];
  final words = {
    for (final l in unit.lessons)
      for (final w in l.items) pictureSlug(w.english),
  };
  for (final b in buildings) {
    if (words.contains(b)) return b;
  }
  const turns = ['house', 'school', 'mosque', 'market'];
  return turns[unit.number % turns.length];
}
