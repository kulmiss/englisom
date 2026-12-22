import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'map_layout.dart';

/// The colors of the drawing behind the lesson path. Units take turns, so
/// two units next to each other never look the same.
@immutable
class SceneColors {
  const SceneColors({
    required this.sky,
    required this.light,
    required this.cloud,
    required this.hillFar,
    required this.hillNear,
    required this.land,
    required this.landShade,
    required this.road,
    required this.roadEdge,
    required this.leaf,
    required this.leafShade,
    required this.trunk,
    required this.hut,
    required this.hutShade,
    required this.window,
    required this.night,
  });

  final Color sky;

  /// The sun, or the moon at night.
  final Color light;
  final Color cloud;
  final Color hillFar;
  final Color hillNear;
  final Color land;
  final Color landShade;
  final Color road;
  final Color roadEdge;
  final Color leaf;
  final Color leafShade;
  final Color trunk;
  final Color hut;
  final Color hutShade;
  final Color window;
  final bool night;

  static SceneColors of(BuildContext context, int unitNumber) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (land, shade, road, edge) = (dark
        ? _nightLands
        : _dayLands)[unitNumber % _dayLands.length];
    return dark
        ? SceneColors(
            sky: skyOf(context),
            light: const Color(0xFFF3E7C4),
            cloud: const Color(0xFF25234F),
            hillFar: const Color(0xFF25234F),
            hillNear: const Color(0xFF1E1C42),
            land: land,
            landShade: shade,
            road: road,
            roadEdge: edge,
            leaf: const Color(0xFF2B6B55),
            leafShade: const Color(0xFF205242),
            trunk: const Color(0xFF6A4A5C),
            hut: const Color(0xFF7A5468),
            hutShade: const Color(0xFF5C3F58),
            window: const Color(0xFFF5C46A),
            night: true,
          )
        : SceneColors(
            sky: skyOf(context),
            light: const Color(0xFFF2B544),
            cloud: const Color(0xFFFFFFFF),
            hillFar: const Color(0xFFBFC8F5),
            hillNear: const Color(0xFFA3AEE9),
            land: land,
            landShade: shade,
            road: road,
            roadEdge: edge,
            leaf: const Color(0xFF3F9A6B),
            leafShade: const Color(0xFF2F7F56),
            trunk: const Color(0xFF8A5A2E),
            hut: const Color(0xFFC98A4A),
            hutShade: const Color(0xFFA96C33),
            window: const Color(0xFF7FB4F5),
            night: false,
          );
  }

  /// The top of Home uses this color too, so the map runs up into it.
  static Color skyOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF12122B)
      : const Color(0xFFDCE8FF);

  // Ground, darker ground, road, road edge.
  static const _dayLands = [
    // Red earth
    (
      Color(0xFFEBB797),
      Color(0xFFDFA481),
      Color(0xFFFBE6D6),
      Color(0xFFCB8C68),
    ),
    // Desert sand
    (
      Color(0xFFEFCF95),
      Color(0xFFE5BE7C),
      Color(0xFFFBEBCB),
      Color(0xFFD9AE68),
    ),
    // Green after the rain
    (
      Color(0xFFBFDDA0),
      Color(0xFFABCD89),
      Color(0xFFF6EBCB),
      Color(0xFF93B871),
    ),
  ];
  static const _nightLands = [
    (
      Color(0xFF432A44),
      Color(0xFF38223A),
      Color(0xFF634460),
      Color(0xFF2C1A2F),
    ),
    (
      Color(0xFF33294F),
      Color(0xFF2A2244),
      Color(0xFF4F4270),
      Color(0xFF231B3B),
    ),
    (
      Color(0xFF1F3A40),
      Color(0xFF193036),
      Color(0xFF3E5A5E),
      Color(0xFF13272C),
    ),
  ];

  @override
  bool operator ==(Object other) =>
      other is SceneColors && other.night == night && other.land == land;

  @override
  int get hashCode => Object.hash(night, land);
}

/// Draws one unit's scene: sky, hills, acacia trees, a Somali hut (aqal)
/// and the road that joins the lessons. All in code: no picture files, and
/// it is only drawn again when the layout or the colors change.
class MapScenePainter extends CustomPainter {
  MapScenePainter({required this.layout, required this.colors});

  final MapLayout layout;
  final SceneColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..isAntiAlias = true;
    canvas.clipRect(Offset.zero & size);

    p.color = colors.sky;
    canvas.drawRect(Offset.zero & size, p);
    _skyThings(canvas, w, p);

    // Hills and ground
    const top = MapLayout.horizonY;
    p.color = colors.hillFar;
    canvas.drawPath(_ridge(w, h, top - 38, 20, 1.6, 0.4), p);
    p.color = colors.hillNear;
    canvas.drawPath(_ridge(w, h, top - 16, 13, 1.2, 2.2), p);
    p.color = colors.land;
    canvas.drawPath(_ridge(w, h, top + 4, 8, 0.7, 4), p);

    // Darker patches along the sides
    p.color = colors.landShade;
    for (var i = 0; i < layout.stops; i++) {
      final left = !layout.isLeft(i);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(left ? 0 : w, layout.centers[i].dy + 60),
          width: w * 0.36,
          height: 130,
        ),
        p,
      );
    }

    final road = _road(w, h);
    p.color = colors.roadEdge;
    canvas.drawPath(road.shift(const Offset(0, 5)), p);
    p.color = colors.road;
    canvas.drawPath(road, p);

    // Beside the building at the end of the road
    final m = layout.landmark;
    final onLeft = m.dx < w / 2;
    _hut(canvas, Offset(onLeft ? 30 : w - 30, m.dy - 2), 0.55, p);
    _acacia(canvas, Offset(onLeft ? w - 24 : 24, m.dy - 8), 0.6, p);

    // Trees and grass between the lessons
    for (var i = 0; i < layout.stops - 1; i++) {
      final a = layout.centers[i], b = layout.centers[i + 1];
      final left = layout.isLeft(i);
      final y = (a.dy + b.dy) / 2;
      // Geelo stands here, so leave the place free.
      if (i + 1 != layout.current) {
        _acacia(canvas, Offset(left ? 14 : w - 14, y + 4), 0.85, p);
      }
      _grass(canvas, Offset(left ? w * 0.9 : w * 0.1, y + 26), p);
      _grass(canvas, Offset(w * (left ? 0.36 : 0.6), y + 6), p);
    }
  }

  void _skyThings(Canvas canvas, double w, Paint p) {
    final sun = Offset(layout.landmark.dx < w / 2 ? w * 0.84 : w * 0.16, 126);
    if (colors.night) {
      p.color = const Color(0xB3F3F2FF);
      for (var i = 0; i < 16; i++) {
        canvas.drawCircle(
          Offset((i * 0.381 % 1) * w, 24 + (i * 47 % 140)),
          i.isEven ? 1.4 : 0.9,
          p,
        );
      }
      final moon = Path()..addOval(Rect.fromCircle(center: sun, radius: 18));
      final bite = Path()
        ..addOval(
          Rect.fromCircle(center: sun + const Offset(9, -6), radius: 16),
        );
      p.color = colors.light;
      canvas.drawPath(Path.combine(PathOperation.difference, moon, bite), p);
    } else {
      p.color = colors.light;
      canvas.drawCircle(sun, 18, p);
      p.color = colors.cloud;
      _cloud(canvas, Offset(w * 0.5, 126), 0.8, p);
    }
    // A bank of clouds where the ground of the next unit ends
    p.color = colors.cloud;
    const puffs = [24.0, 14.0, 19.0, 11.0, 21.0];
    for (var i = 0; i * 30 < w + 30; i++) {
      canvas.drawCircle(Offset(i * 30, -4), puffs[i % puffs.length], p);
    }
  }

  void _cloud(Canvas canvas, Offset at, double s, Paint p) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: at, width: 60 * s, height: 16 * s),
        Radius.circular(8 * s),
      ),
      p,
    );
    canvas.drawCircle(at + Offset(-10 * s, -8 * s), 12 * s, p);
    canvas.drawCircle(at + Offset(9 * s, -6 * s), 9 * s, p);
  }

  Path _ridge(
    double w,
    double h,
    double y,
    double up,
    double waves,
    double at,
  ) {
    final path = Path()..moveTo(0, h);
    for (var i = 0; i <= 24; i++) {
      final t = i / 24;
      path.lineTo(t * w, y - math.sin(at + t * waves * 2 * math.pi) * up);
    }
    return path
      ..lineTo(w, h)
      ..close();
  }

  /// A smooth road through every stop, wide near and narrow far away.
  Path _road(double w, double h) {
    final n = layout.stops;
    final points = [
      (Offset(w * 0.45, h + 40), 108.0),
      for (var i = 0; i < n; i++)
        (
          layout.centers[i] + const Offset(0, 6),
          n == 1 ? 40 : 90 - 54 * i / (n - 1),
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

  void _shadow(Canvas canvas, double width, Paint p) {
    p.color = const Color(0x1F14142B);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 1), width: width, height: 8),
      p,
    );
  }

  void _acacia(Canvas canvas, Offset at, double s, Paint p) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(s);
    _shadow(canvas, 52, p);
    final trunk = Paint()
      ..color = colors.trunk
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(0, -26)
        ..lineTo(-19, -46)
        ..moveTo(0, -26)
        ..lineTo(18, -48),
      trunk,
    );
    p.color = colors.leaf;
    canvas.drawPath(
      Path()
        ..moveTo(-46, -44)
        ..cubicTo(-44, -60, -20, -66, 0, -64)
        ..cubicTo(24, -68, 46, -60, 48, -46)
        ..cubicTo(30, -40, -28, -38, -46, -44)
        ..close(),
      p,
    );
    p.color = colors.leafShade;
    canvas.drawPath(
      Path()
        ..moveTo(-46, -44)
        ..cubicTo(-28, -38, 30, -40, 48, -46)
        ..cubicTo(34, -51, -34, -50, -46, -44)
        ..close(),
      p,
    );
    canvas.restore();
  }

  /// An aqal, the round Somali house made of sticks and mats.
  void _hut(Canvas canvas, Offset at, double s, Paint p) {
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(s);
    _shadow(canvas, 80, p);
    p.color = colors.hut;
    canvas.drawPath(
      Path()
        ..moveTo(-36, 0)
        ..cubicTo(-36, -34, -18, -46, 0, -46)
        ..cubicTo(18, -46, 36, -34, 36, 0)
        ..close(),
      p,
    );
    p.color = colors.hutShade;
    canvas.drawPath(
      Path()
        ..moveTo(0, -46)
        ..cubicTo(18, -46, 36, -34, 36, 0)
        ..lineTo(18, 0)
        ..cubicTo(20, -24, 14, -40, 0, -46)
        ..close(),
      p,
    );
    p.color = colors.road;
    for (final (y, half) in const [(-14.0, 33.0), (-30.0, 26.0)]) {
      for (var x = -half + 2; x < half - 4; x += 9) {
        canvas.drawRect(Rect.fromLTWH(x, y, 5, 2.5), p);
      }
    }
    p.color = colors.window;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(-9, -25, 18, 25),
        topLeft: const Radius.circular(9),
        topRight: const Radius.circular(9),
      ),
      p,
    );
    canvas.restore();
  }

  void _grass(Canvas canvas, Offset at, Paint p) {
    final blade = Paint()
      ..color = colors.leaf
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(at.dx, at.dy)
        ..relativeQuadraticBezierTo(-2, -8, -7, -10)
        ..moveTo(at.dx, at.dy)
        ..relativeLineTo(0, -13)
        ..moveTo(at.dx, at.dy)
        ..relativeQuadraticBezierTo(2, -8, 7, -10),
      blade,
    );
  }

  @override
  bool shouldRepaint(MapScenePainter old) =>
      old.colors != colors ||
      old.layout.width != layout.width ||
      old.layout.height != layout.height ||
      old.layout.stops != layout.stops ||
      old.layout.current != layout.current;
}
