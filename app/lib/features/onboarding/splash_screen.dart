import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../data/app_prefs.dart';
import '../../data/auth.dart';

/// About 1 second of Geelo on navy, then welcome (new) or home (returning).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final auth = ref.read(authProvider);
    await Future.wait([
      auth.restore(),
      Future<void>.delayed(const Duration(milliseconds: 900)),
    ]);
    if (!mounted) return;
    final onboarded = ref.read(appPrefsProvider).onboarded;
    final needsSignIn = auth.hasServer && !auth.signedIn;
    context.go(!onboarded ? '/welcome' : (needsSignIn ? '/sign-in' : '/home'));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Geelo(size: 150, mood: GeeloMood.cheer),
            const SizedBox(height: 12),
            Text(
              'EngliSom',
              style: AppText.display.copyWith(color: const Color(0xFFF3F2FF)),
            ),
          ],
        ),
      ),
    );
  }
}
