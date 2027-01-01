import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'motion.dart';

/// The hearts left in a lesson. When one is lost, the heart breaks in two
/// halves that fall, and a new heart grows in its place.
class HeartCounter extends StatefulWidget {
  const HeartCounter({
    super.key,
    required this.hearts,
    required this.unlimited,
  });

  final int hearts;
  final bool unlimited;

  @override
  State<HeartCounter> createState() => _HeartCounterState();
}

class _HeartCounterState extends State<HeartCounter>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  @override
  void didUpdateWidget(HeartCounter old) {
    super.didUpdateWidget(old);
    if (widget.hearts < old.hearts &&
        !widget.unlimited &&
        !reduceMotion(context)) {
      _ctrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  static const _size = 24.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget heart(Color color) =>
        Icon(Icons.favorite_rounded, color: color, size: _size);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) {
        final t = _ctrl.value;
        final fall = Curves.easeIn.transform((t / 0.7).clamp(0.0, 1.0));
        final grow = Curves.easeOutBack.transform(
          ((t - 0.55) / 0.45).clamp(0.0, 1.0),
        );

        Widget half({required bool left}) => Transform.translate(
          offset: Offset((left ? -7 : 7) * fall, 16 * fall),
          child: Transform.rotate(
            angle: (left ? -0.6 : 0.6) * fall,
            child: ClipPath(
              clipper: _HalfHeart(left: left),
              child: heart(c.red.withValues(alpha: 1 - fall)),
            ),
          ),
        );

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: _size,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Transform.scale(scale: grow, child: heart(c.red)),
                  if (t < 0.7) ...[half(left: true), half(left: false)],
                ],
              ),
            ),
            const SizedBox(width: 4),
            Transform.scale(
              scale: 1 + 0.4 * (1 - t) * (t > 0 ? 1 : 0),
              child: Text(
                widget.unlimited ? '∞' : '${widget.hearts}',
                style: AppText.stat.copyWith(color: c.red),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// One half of the heart, cut along a zigzag.
class _HalfHeart extends CustomClipper<Path> {
  const _HalfHeart({required this.left});
  final bool left;

  @override
  Path getClip(Size s) {
    final edge = left ? 0.0 : s.width;
    return Path()
      ..moveTo(edge, 0)
      ..lineTo(s.width * 0.5, 0)
      ..lineTo(s.width * 0.42, s.height * 0.35)
      ..lineTo(s.width * 0.58, s.height * 0.55)
      ..lineTo(s.width * 0.45, s.height * 0.75)
      ..lineTo(s.width * 0.5, s.height)
      ..lineTo(edge, s.height)
      ..close();
  }

  @override
  bool shouldReclip(_HalfHeart old) => old.left != left;
}
