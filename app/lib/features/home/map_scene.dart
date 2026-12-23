import 'package:material_ui/material_ui.dart';

import '../../core/widgets/landscape.dart';
import 'map_layout.dart';

/// Draws one unit's road that joins the lessons, with a few trees beside it.
/// The page behind it stays plain, so the lessons are easy to see. It is
/// only drawn again when the layout or the colors change.
class MapScenePainter extends CustomPainter {
  MapScenePainter({required this.layout, required this.colors});

  final MapLayout layout;
  final SceneColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);

    final road = _road(w, h);
    final p = Paint()..color = colors.roadEdge;
    canvas.drawPath(road.shift(const Offset(0, 4)), p);
    p.color = colors.road;
    canvas.drawPath(road, p);

    for (var i = 0; i < layout.stops - 1; i++) {
      // Geelo stands here, so leave the place free.
      if (i + 1 == layout.current) continue;
      final y = (layout.centers[i].dy + layout.centers[i + 1].dy) / 2;
      final x = layout.isLeft(i) ? 30.0 : w - 30;
      paintAcacia(canvas, Offset(x, y + 16), 0.62, colors);
    }
  }

  /// A smooth road through every stop, a little narrower far away.
  Path _road(double w, double h) {
    final n = layout.stops;
    final points = [
      (Offset(w * 0.45, h + 40), 56.0),
      for (var i = 0; i < n; i++)
        (
          layout.centers[i] + const Offset(0, 6),
          n == 1 ? 40 : 54 - 18 * i / (n - 1),
        ),
      (Offset(w * 0.5, layout.landmark.dy - 7), 17.0),
      (layout.landmark + const Offset(0, 1), 13.0),
    ];
    final left = <Offset>[], right = <Offset>[];
    Offset at(int i) => points[i.clamp(0, points.length - 1)].$1;
    for (var i = 0; i < points.length - 1; i++) {
      const steps = 14;
      for (var k = 0; k <= steps; k++) {
        final t = k / steps;
        final a = at(i - 1), b = at(i), c = at(i + 1), d = at(i + 2);
        // Catmull-Rom curve, and its direction for the road's width
        final pos =
            (b * 2 +
                (c - a) * t +
                (a * 2 - b * 5 + c * 4 - d) * (t * t) +
                (b * 3 - a - c * 3 + d) * (t * t * t)) *
            0.5;
        final dir =
            (c - a) +
            (a * 2 - b * 5 + c * 4 - d) * (2 * t) +
            (b * 3 - a - c * 3 + d) * (3 * t * t);
        final len = dir.distance == 0 ? 1.0 : dir.distance;
        final half = (points[i].$2 + (points[i + 1].$2 - points[i].$2) * t) / 2;
        final side = Offset(-dir.dy, dir.dx) * (half / len);
        left.add(pos + side);
        right.add(pos - side);
      }
    }
    return Path()..addPolygon([...left, ...right.reversed], true);
  }

  @override
  bool shouldRepaint(MapScenePainter old) =>
      old.colors != colors ||
      old.layout.width != layout.width ||
      old.layout.height != layout.height ||
      old.layout.stops != layout.stops ||
      old.layout.current != layout.current;
}
