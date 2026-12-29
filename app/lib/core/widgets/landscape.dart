import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// The colors of the landscape: the top of every tab and the road on Home.
@immutable
class SceneColors {
  const SceneColors._({
    required this.sky,
    required this.hillFar,
    required this.hillNear,
    required this.land,
    required this.road,
    required this.roadEdge,
    required this.leaf,
    required this.leafShade,
    required this.trunk,
  });

  final Color sky;
  final Color hillFar;
  final Color hillNear;
  final Color land;
  final Color road;
  final Color roadEdge;
  final Color leaf;
  final Color leafShade;
  final Color trunk;

  static const _day = SceneColors._(
    sky: Color(0xFFDCE8FF),
    hillFar: Color(0xFFBFC8F5),
    hillNear: Color(0xFFA3AEE9),
    land: Color(0xFFEFCF95),
    road: Color(0xFFF7E8C8),
    roadEdge: Color(0xFFEAD6AC),
    leaf: Color(0xFF3F9A6B),
    leafShade: Color(0xFF2F7F56),
    trunk: Color(0xFF8A5A2E),
  );

  static const _night = SceneColors._(
    sky: Color(0xFF12122B),
    hillFar: Color(0xFF25234F),
    hillNear: Color(0xFF1E1C42),
    land: Color(0xFF33294F),
    road: Color(0xFF26233F),
    roadEdge: Color(0xFF1B1930),
    leaf: Color(0xFF2B6B55),
    leafShade: Color(0xFF205242),
    trunk: Color(0xFF6A4A5C),
  );

  static SceneColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _night : _day;
}

/// The calm landscape at the top of every tab, with [child] (the title or
/// the stats) in the sky. Each tab has its own building.
class PageScene extends StatelessWidget {
  const PageScene({
    super.key,
    required this.picture,
    required this.child,
    this.drawPage = true,
  });

  /// The building's picture, e.g. "assets/pictures/school.webp".
  final String picture;
  final Widget child;

  /// Draws the top of the page, with round corners, under the landscape.
  final bool drawPage;

  static const height = 142.0;
  static const _pictureSize = 60.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      // The scene has a fixed height, so very big phone text is limited.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _LandscapePainter(
                    colors: SceneColors.of(context),
                    page: drawPage ? context.colors.bg : null,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 58,
              top: 66,
              width: _pictureSize,
              height: _pictureSize,
              child: Image.asset(
                picture,
                cacheHeight:
                    (_pictureSize * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(left: 20, right: 20, top: 8, height: 48, child: child),
          ],
        ),
      ),
    );
  }
}

/// Draws the sky, two rows of hills, the ground and two trees. All in code,
/// and only drawn again when the colors change.
class _LandscapePainter extends CustomPainter {
  const _LandscapePainter({required this.colors, required this.page});

  final SceneColors colors;
  final Color? page;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..color = colors.sky;
    canvas.drawRect(Offset.zero & size, p);
    p.color = colors.hillFar;
    canvas.drawPath(_ridge(size, 88, 13, 1.3, 0.4), p);
    p.color = colors.hillNear;
    canvas.drawPath(_ridge(size, 102, 8, 1.1, 2.4), p);
    p.color = colors.land;
    canvas.drawPath(_ridge(size, 114, 3, 0.7, 4), p);
    paintAcacia(canvas, const Offset(46, 124), 0.62, colors);
    paintAcacia(canvas, Offset(w - 26, 122), 0.5, colors);
    final page = this.page;
    if (page == null) return;
    // The page starts here, with round corners.
    p.color = page;
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTRB(0, h - 14, w, h + 1),
        topLeft: const Radius.circular(14),
        topRight: const Radius.circular(14),
      ),
      p,
    );
  }

  Path _ridge(Size size, double y, double up, double waves, double at) {
    final path = Path()..moveTo(0, size.height);
    for (var i = 0; i <= 24; i++) {
      final t = i / 24;
      path.lineTo(
        t * size.width,
        y - math.sin(at + t * waves * 2 * math.pi) * up,
      );
    }
    return path
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldRepaint(_LandscapePainter old) =>
      old.colors != colors || old.page != page;
}

/// An acacia tree that stands at [at]. [scale] 1 is 96 wide.
void paintAcacia(Canvas canvas, Offset at, double scale, SceneColors colors) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.scale(scale);
  final p = Paint()..color = const Color(0x1F14142B);
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(0, 1), width: 52, height: 8),
    p,
  );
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
