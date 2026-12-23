import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_text.dart';

/// Links to the privacy and terms pages (on the server's website).
class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pages = [
      (So.privacy, sitePage('privacy')),
      (So.termsLink, sitePage('terms')),
    ];
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (final (label, page) in pages)
          if (page != null)
            TextButton(
              onPressed: () =>
                  launchUrl(page, mode: LaunchMode.externalApplication),
              child: Text(
                label,
                style: AppText.caption.copyWith(color: color, letterSpacing: 0),
              ),
            ),
      ],
    );
  }
}
