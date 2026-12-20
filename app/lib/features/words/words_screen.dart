import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/widgets/placeholder_screen.dart';

class WordsScreen extends StatelessWidget {
  const WordsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(title: So.tabWords);
}
