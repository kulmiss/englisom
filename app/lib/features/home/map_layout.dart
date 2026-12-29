import 'dart:ui';

/// Where everything stands in one unit's scene on the journey map.
/// Plain numbers only, so it is quick to work out and easy to test.
///
/// The learner climbs: the first lesson is at the bottom and the reward
/// chest is at the top. Stop 0 is the first lesson and
/// the last stop is the chest.
class MapLayout {
  MapLayout({
    required this.width,
    required int lessons,
    this.current,
    this.bottomSpace = 0,
  }) : stops = lessons + 1 {
    var y = chestY;
    final ys = List.filled(stops, y);
    for (var i = stops - 2; i >= 0; i--) {
      y += _step;
      // Geelo stands just under the building.
      if (i == current && i == stops - 2) y += _geeloGap;
      ys[i] = y;
    }
    centers = [for (var i = 0; i < stops; i++) Offset(_x(i), ys[i])];
    height = ys.first + 70 + gap + bottomSpace;
  }

  final double width;
  final int stops;

  /// The stop of the current lesson, if it is in this unit.
  final int? current;

  /// Extra ground under the first unit, so the bottom card hides nothing.
  final double bottomSpace;

  late final List<Offset> centers;
  late final double height;

  static const chestY = 172.0;

  /// Free space between the last lesson and the next unit's name.
  static const gap = 24.0;
  static const _step = 106.0;

  /// More room for Geelo beside the last lesson.
  static const _geeloGap = 26.0;

  bool isLeft(int stop) => stop.isEven;

  double _x(int stop) => width * (isLeft(stop) ? 0.27 : 0.68);

  /// Buttons get a little smaller as they get further away.
  double sizeOf(int stop) => stop == current
      ? 78
      : lerpDouble(70, 54, stops == 1 ? 1 : stop / (stops - 1))!;

  Offset get chest => centers.last;

  /// The building at the end of the road, on the other side of the chest.
  Offset get landmark =>
      Offset(width * (isLeft(stops - 1) ? 0.72 : 0.28), chestY + 2);
}
