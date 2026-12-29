import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// A progress bar. When it grows, a light runs over it once.
class ShinyBar extends StatefulWidget {
  const ShinyBar({
    super.key,
    required this.value,
    required this.color,
    required this.track,
    this.height = 14,
  });

  /// 0 to 1.
  final double value;
  final Color color;
  final Color track;
  final double height;

  @override
  State<ShinyBar> createState() => _ShinyBarState();
}

class _ShinyBarState extends State<ShinyBar>
    with SingleTickerProviderStateMixin {
  late final _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
    value: 1,
  );
  late double _from = widget.value;

  @override
  void didUpdateWidget(ShinyBar old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    // Start from what is on the screen now, also in the middle of a move.
    _from = _filled(_from, old.value, _ctrl.value);
    reduceMotion(context) ? _ctrl.value = 1 : _ctrl.forward(from: 0);
  }

  static double _filled(double from, double to, double t) =>
      from +
      (to - from) * const Interval(0, 0.5, curve: Curves.easeOut).transform(t);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      value: '${(widget.value * 100).round()}%',
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size(double.infinity, widget.height),
          painter: _BarPainter(
            anim: _ctrl,
            from: _from,
            to: widget.value,
            color: widget.color,
            track: widget.track,
          ),
        ),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.anim,
    required this.from,
    required this.to,
    required this.color,
    required this.track,
  }) : super(repaint: anim);

  final Animation<double> anim;
  final double from, to;
  final Color color, track;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final radius = Radius.circular(h / 2);
    final paint = Paint()..color = track;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      paint,
    );

    final t = anim.value;
    final width = size.width * _ShinyBarState._filled(from, to, t).clamp(0, 1);
    if (width <= 0) return;
    // Never thinner than a dot, so the ends stay round.
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, width < h ? h : width, h),
      radius,
    );
    canvas.drawRRect(bar, paint..color = color);

    // A soft line of light along the top.
    if (bar.width > h * 1.5) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(h / 2, h * 0.22, bar.width - h, h * 0.2),
          radius,
        ),
        paint..color = const Color(0x40FFFFFF),
      );
    }

    // The light that runs over the bar.
    if (t > 0.2 && t < 1 && to > from) {
      final x = -h * 2 + (bar.width + h * 4) * ((t - 0.2) / 0.8);
      canvas
        ..save()
        ..clipRRect(bar)
        ..drawPath(
          Path()
            ..moveTo(x, h)
            ..lineTo(x + h * 0.7, 0)
            ..lineTo(x + h * 2, 0)
            ..lineTo(x + h * 1.3, h)
            ..close(),
          paint..color = const Color(0x80FFFFFF),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.track != track;
}
