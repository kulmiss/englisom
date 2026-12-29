import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'geelo.dart';
import 'tactile_button.dart';

/// A friendly Geelo message, used for errors and empty lists.
class GeeloMessage extends StatelessWidget {
  const GeeloMessage({
    super.key,
    required this.title,
    required this.message,
    this.mood = GeeloMood.sad,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final GeeloMood mood;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final message = _message(context);
      // A small phone or big text: scroll instead of overflowing.
      if (!box.hasBoundedHeight) return message;
      return SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: Center(child: message),
        ),
      );
    },
  );

  Widget _message(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Geelo(size: 120, mood: mood),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.heading.copyWith(color: c.ink),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppText.body.copyWith(color: c.muted),
          ),
          if (actionLabel != null) ...[
            const SizedBox(height: 24),
            TactileButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
