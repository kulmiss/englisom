import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/pictures.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../data/models.dart';
import '../lesson/widgets.dart';

/// A word row: English big and dark, Somali smaller under it. A word without
/// a picture gets a listen button in its place, so all rows line up.
class WordTile extends ConsumerWidget {
  const WordTile({super.key, required this.item, this.trailing, this.onTap});

  final WordItem item;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              if (wordPicture(item.english, item.imageUrl)
                  case final picture?) ...[
                SizedBox(
                  width: 48,
                  height: 44,
                  child: PictureImage(
                    source: picture,
                    cacheSize: (44 * MediaQuery.devicePixelRatioOf(context))
                        .round(),
                  ),
                ),
                const SizedBox(width: 12),
              ] else ...[
                IconButton(
                  tooltip: So.listen,
                  onPressed: () => ref.read(audioProvider).speak(item.english),
                  style: IconButton.styleFrom(
                    backgroundColor: c.primarySoft,
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(Icons.volume_up_rounded, color: c.primary),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.english,
                      style: AppText.heading.copyWith(
                        color: c.ink,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      item.somali,
                      style: AppText.label.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
