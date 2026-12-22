import 'dart:ui';

/// Where everything stands in one unit's scene on the journey map.
/// Plain numbers only, so it is quick to work out and easy to test.
///
/// The learner climbs: the first lesson is at the bottom and the reward
/// chest is at the top, near the horizon. Stop 0 is the first lesson and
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
      y += _gap;
      if (i + 1 == current) y += _labelGap;
      // Geelo stands under the chest's name.
      if (i == current && i == stops - 2) y += _labelGap;
      ys[i] = y;
    }
    centers = [for (var i = 0; i < stops; i++) Offset(_x(i), ys[i])];
    height = ys.first + 78 + bottomSpace;
  }

  final double width;
  final int stops;

  /// The stop of the current lesson, if it is in this unit.
  final int? current;

  /// Extra ground under the first unit, so the bottom card hides nothing.
  final double bottomSpace;

  late final List<Offset> centers;
  late final double height;

  static const chestY = 208.0;
  static const horizonY = 184.0;
  static const _gap = 106.0;

  /// The current lesson has its name under it, so it needs more room.
  static const _labelGap = 26.0;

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
