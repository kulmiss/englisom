import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/landscape.dart';
import '../../core/widgets/stats_bar.dart';

/// The top of Home: the landscape with the streak, points and hearts. While
/// the learner scrolls, the landscape folds up to a slim bar, so there is
/// more room for the map. The numbers always stay in view.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.fold,
    required this.streak,
    required this.points,
    required this.hearts,
    required this.unlimitedHearts,
  });

  /// 0 is open and 1 is folded.
  final ValueListenable<double> fold;
  final int streak;
  final int points;
  final int hearts;
  final bool unlimitedHearts;

  static const _corner = 14.0;

  /// The numbers, a little sky around them, and the round corners.
  static const _slim = 8.0 + 48 + 8 + _corner;

  /// How much of the map's page the open header covers.
  static double heightOf(BuildContext context) =>
      MediaQuery.paddingOf(context).top + PageScene.height - _corner;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder(
      valueListenable: fold,
      // Made once: folding only cuts it shorter.
      child: Column(
        children: [
          Container(height: top, color: SceneColors.of(context).sky),
          PageScene(
            picture: 'assets/pictures/city.webp',
            drawPage: false,
            child: StatsBar(
              streak: streak,
              points: points,
              hearts: hearts,
              unlimitedHearts: unlimitedHearts,
            ),
          ),
        ],
      ),
      builder: (_, fold, child) => ClipPath(
        clipper: const _PageEdge(_corner),
        child: SizedBox(
          height: top + PageScene.height - (PageScene.height - _slim) * fold,
          child: OverflowBox(
            alignment: Alignment.topCenter,
            maxHeight: top + PageScene.height,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Cuts the bottom so the map's page seems to have round top corners.
class _PageEdge extends CustomClipper<Path> {
  const _PageEdge(this.radius);
  final double radius;

  @override
  Path getClip(Size s) {
    final r = Radius.circular(radius);
    return Path()
      ..lineTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..arcToPoint(
        Offset(s.width - radius, s.height - radius),
        radius: r,
        clockwise: false,
      )
      ..lineTo(radius, s.height - radius)
      ..arcToPoint(Offset(0, s.height), radius: r, clockwise: false)
      ..close();
  }

  @override
  bool shouldReclip(_PageEdge old) => old.radius != radius;
}
