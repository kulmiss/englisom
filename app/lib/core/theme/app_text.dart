import 'package:material_ui/material_ui.dart';

/// Text styles (UI-UX-STANDARDS.md, section 2). Font: Nunito.
/// Weights: 600 body, 700 labels, 800 titles and buttons.
class AppText {
  AppText._();

  static const family = 'Nunito';

  static TextStyle _s(double size, double height, int weight,
          {double spacing = -0.2}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        height: height / size,
        fontWeight: FontWeight.values[(weight ~/ 100) - 1],
        fontVariations: [FontVariation('wght', weight.toDouble())],
        letterSpacing: spacing,
      );

  static final display = _s(30, 34, 800, spacing: -0.5);
  static final title = _s(24, 30, 800, spacing: -0.5);
  static final heading = _s(20, 26, 800);
  static final body = _s(15, 22, 600);
  static final label = _s(13, 18, 700);
  static final caption = _s(11, 14, 700, spacing: 0.8);
  static final button = _s(16, 20, 800, spacing: 0.4);
  static final stat = _s(16, 20, 800, spacing: 0);
}
