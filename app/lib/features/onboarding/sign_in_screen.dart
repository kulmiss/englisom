import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/fill_or_scroll.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/auth.dart';
import '../../data/progress.dart';
import '../lesson/lesson_controller.dart';
import '../settings/legal_links.dart';

/// Google sign-in. A new learner can try 1 lesson first.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  bool _busy = false;

  Future<void> _signIn() async {
    final auth = ref.read(authProvider);
    if (!auth.hasServer) {
      // Sample mode: no server to sign in to.
      context.go('/home');
      return;
    }
    setState(() => _busy = true);
    final error = await auth.signInWithGoogle();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error == null) {
      context.go('/home');
      return;
    }
    final message = switch (error) {
      SignInError.cancelled => So.signInCancelled,
      SignInError.blocked => So.signInBlocked,
      SignInError.noInternet => So.needInternet,
      SignInError.failed => So.errorTitle,
    };
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const light = Color(0xFFF1F5FB);
    final auth = ref.watch(authProvider);
    final triedLesson = ref.watch(
      progressProvider.select((p) => p.completed.isNotEmpty),
    );
    return Scaffold(
      backgroundColor: c.navy,
      body: SafeArea(
        child: FillOrScroll(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            children: [
              const Spacer(),
              const Geelo(size: 150, mood: GeeloMood.cheer),
              const SizedBox(height: 20),
              Text(
                So.signInTitle,
                textAlign: TextAlign.center,
                style: AppText.title.copyWith(color: light),
              ),
              const SizedBox(height: 8),
              Text(
                So.signInBody,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  color: light.withValues(alpha: .8),
                ),
              ),
              if (!auth.hasServer) ...[
                const SizedBox(height: 12),
                Text(
                  So.noServer,
                  textAlign: TextAlign.center,
                  style: AppText.label.copyWith(color: c.gold),
                ),
              ],
              const Spacer(),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                )
              else
                TactileButton(
                  label: So.signInGoogle,
                  icon: Icons.login_rounded,
                  style: TactileStyle.secondary,
                  onPressed: _signIn,
                ),
              const SizedBox(height: 8),
              if (auth.hasServer && !triedLesson)
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => context.push('/lesson/$trialLessonId'),
                  child: Text(
                    So.tryFirst.toUpperCase(),
                    style: AppText.label.copyWith(color: light),
                  ),
                ),
              Text(
                So.terms,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(
                  color: light.withValues(alpha: .7),
                  letterSpacing: 0,
                ),
              ),
              LegalLinks(color: light.withValues(alpha: .9)),
            ],
          ),
        ),
      ),
    );
  }
}
