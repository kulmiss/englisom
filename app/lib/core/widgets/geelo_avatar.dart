import 'package:material_ui/material_ui.dart';

import 'geelo.dart';

/// The learner's avatar: Geelo on a colored circle.
class GeeloAvatar extends StatelessWidget {
  const GeeloAvatar({super.key, required this.index, this.size = 64});

  final int index;
  final double size;

  /// Avatar background colors (from the token set).
  static const colors = [
    Color(0xFFF2B544),
    Color(0xFF1B66D1),
    Color(0xFF0E8A5C),
    Color(0xFFD93A4A),
    Color(0xFF0F2A52),
    Color(0xFF62AEFF),
  ];

  static const moods = [
    GeeloMood.happy,
    GeeloMood.cheer,
    GeeloMood.happy,
    GeeloMood.cheer,
    GeeloMood.happy,
    GeeloMood.cheer,
  ];

  @override
  Widget build(BuildContext context) {
    final i = index % colors.length;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors[i],
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      alignment: Alignment.center,
      child: Geelo(size: size * 0.85, mood: moods[i], animate: false),
    );
  }
}
