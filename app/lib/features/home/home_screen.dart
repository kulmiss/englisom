import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/widgets/placeholder_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(title: So.tabHome);
}
