import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/fill_or_scroll.dart';
import '../../core/widgets/tactile_button.dart';

/// First screen for new learners.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const light = Color(0xFFF1F5FB);
    return Scaffold(
      backgroundColor: c.navy,
      body: SafeArea(
        child: FillOrScroll(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            children: [
              const Spacer(),
              const Geelo(size: 170, mood: GeeloMood.cheer),
              const SizedBox(height: 16),
              Text(
                'EngliSom',
                style: AppText.display.copyWith(color: light, fontSize: 38),
              ),
              const SizedBox(height: 12),
              Text(
                So.tagline,
                textAlign: TextAlign.center,
                style: AppText.heading.copyWith(color: light),
              ),
              const SizedBox(height: 12),
              Text(
                So.taglineBody,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: light.withValues(alpha: .8),
                ),
              ),
              const Spacer(),
              TactileButton(
                label: So.getStarted,
                style: TactileStyle.gold,
                onPressed: () => context.go('/onboarding'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/sign-in'),
                child: Text(
                  So.haveAccount.toUpperCase(),
                  style: AppText.label.copyWith(color: light),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
