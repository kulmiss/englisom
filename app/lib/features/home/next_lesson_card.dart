import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/pictures.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/models.dart';
import '../lesson/widgets.dart';

/// The card at the bottom of Home: the next lesson with one big button.
class NextLessonCard extends StatelessWidget {
  const NextLessonCard({
    super.key,
    required this.lesson,
    required this.onStart,
  });

  final Lesson lesson;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [c.shadow],
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
        child: Row(
          children: [
            _picture(context, lesson),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.stat.copyWith(color: c.ink),
                  ),
                  if (lesson.isDownloaded)
                    Text(
                      '${lesson.items.length} ${So.words}',
                      style: AppText.label.copyWith(color: c.muted),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 116,
              child: TactileButton(label: So.start, onPressed: onStart),
            ),
          ],
        ),
      ),
    );
  }

  /// The first word of the lesson that has a picture (in the app or
  /// uploaded in admin).
  Widget _picture(BuildContext context, Lesson lesson) {
    final c = context.colors;
    String? source;
    for (final w in lesson.items) {
      source = wordPicture(w.english, w.imageUrl);
      if (source != null) break;
    }
    return Container(
      width: 56,
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: source == null
          ? Icon(Icons.menu_book_rounded, color: c.primary, size: 28)
          : PictureImage(
              source: source,
              cacheSize: (48 * MediaQuery.devicePixelRatioOf(context)).round(),
            ),
    );
  }
}
