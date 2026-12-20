import 'package:material_ui/material_ui.dart';

import '../../core/widgets/placeholder_screen.dart';

/// The lesson player. Built in the next step.
class LessonScreen extends StatelessWidget {
  const LessonScreen({super.key, required this.lessonId});

  final int lessonId;

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: PlaceholderScreen(title: 'Cashar'));
}
