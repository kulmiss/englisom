import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/audio.dart';
import '../../core/l10n/so.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/whatsapp.dart';
import '../../core/widgets/celebration.dart';
import '../../core/widgets/fill_or_scroll.dart';
import '../../core/widgets/flame.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/sound_on_show.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/auth.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import 'lesson_controller.dart';

/// Text on the blue "words learned" card.
const lessonDoneWhite = Color(0xFFFFFFFF);

/// Lesson end: points, accuracy, time and words learned.
class LessonDoneScreen extends ConsumerWidget {
  const LessonDoneScreen({super.key, required this.summary});
  final LessonSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final s = summary;
    final mins = s.duration.inMinutes;
    final secs = (s.duration.inSeconds % 60).toString().padLeft(2, '0');
    final failed = s.testPassed == false;
    return SoundOnShow(
      sound: failed ? Sfx.fail : Sfx.complete,
      child: Confetti(
        on: !failed,
        child: Scaffold(
          body: SafeArea(
            child: FillOrScroll(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                children: [
                  const Spacer(),
                  failed
                      ? const Geelo(size: 160)
                      : const CelebratingGeelo(size: 160),
                  const SizedBox(height: 16),
                  Text(
                    switch (s.testPassed) {
                      null => So.lessonDone,
                      true => So.unitTestPassed,
                      false => So.unitTestFailed,
                    },
                    textAlign: TextAlign.center,
                    style: AppText.display.copyWith(color: c.goldText),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    failed ? So.unitTestFailedBody : So.geeloProud,
                    textAlign: TextAlign.center,
                    style: AppText.body.copyWith(color: c.muted),
                  ),
                  if (s.perfect) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: c.gold.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        So.perfectLesson,
                        style: AppText.label.copyWith(color: c.goldText),
                      ),
                    ),
                  ],
                  const Spacer(),
                  Row(
                    children: [
                      _StatCard(
                        order: 1,
                        title: So.points,
                        value: '${s.points}',
                        count: s.points,
                        icon: Icons.star_rounded,
                        color: c.gold,
                        onColor: c.onGold,
                        valueColor: c.goldText,
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        order: 2,
                        title: So.accuracy,
                        value: '${(s.accuracy * 100).round()}%',
                        count: (s.accuracy * 100).round(),
                        suffix: '%',
                        icon: Icons.check_circle_rounded,
                        // Deep green: the small title stays readable
                        // (4.5:1) in light and dark mode.
                        color: c.successDeep,
                        onColor: c.surface,
                        valueColor: c.success,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _StatCard(
                        order: 3,
                        title: So.time,
                        value: '$mins:$secs',
                        icon: Icons.schedule_rounded,
                        color: c.primary,
                        onColor: c.onPrimary,
                        valueColor: c.primary,
                      ),
                      const SizedBox(width: 8),
                      _StatCard(
                        order: 4,
                        title: So.wordsLearned,
                        value: '${s.wordsLearned}',
                        icon: Icons.menu_book_rounded,
                        color: c.primaryDeep,
                        // White in both modes (dark mode's surface is too dark
                        // on this blue).
                        onColor: lessonDoneWhite,
                        valueColor: c.ink,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  TactileButton(
                    label: So.continueBtn,
                    onPressed: () {
                      // A guest who tried the first lesson signs in next.
                      final auth = ref.read(authProvider);
                      if (auth.hasServer && !auth.signedIn) {
                        return context.go('/sign-in');
                      }
                      s.dailyGoalReached
                          ? context.pushReplacement('/daily-goal')
                          : context.go('/home');
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.order,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.onColor,
    required this.valueColor,
    this.count,
    this.suffix = '',
  });

  /// The cards pop in one after another.
  final int order;

  /// When set, the number counts up from 0.
  final int? count;
  final String suffix;

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final Color onColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Semantics(
        label: '$title: $value',
        excludeSemantics: true,
        child: PopIn(
          order: order,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.all(2),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    title.toUpperCase(),
                    style: AppText.caption.copyWith(color: onColor),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: c.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: color, size: 22),
                      const SizedBox(width: 6),
                      // Big text on a small phone: the number gets smaller.
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: count == null
                              ? Text(
                                  value,
                                  style: AppText.title.copyWith(
                                    color: valueColor,
                                  ),
                                )
                              : CountUp(
                                  value: count!,
                                  suffix: suffix,
                                  style: AppText.title.copyWith(
                                    color: valueColor,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen celebration when the daily goal is reached.
class DailyGoalScreen extends ConsumerWidget {
  const DailyGoalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final p = ref.watch(progressProvider);
    return SoundOnShow(
      sound: Sfx.goal,
      child: Confetti(
        child: Scaffold(
          backgroundColor: c.navy,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                children: [
                  // Scrolls when the phone is small or its text is big.
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0.6, end: 1),
                              duration: MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 600),
                              curve: Curves.elasticOut,
                              builder: (_, v, child) =>
                                  Transform.scale(scale: v, child: child),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox(
                                    width: 220,
                                    height: 220,
                                    child: CircularProgressIndicator(
                                      value: 1,
                                      strokeWidth: 14,
                                      color: c.gold,
                                    ),
                                  ),
                                  const CelebratingGeelo(size: 130),
                                ],
                              ),
                            ),
                            const SizedBox(height: 28),
                            Text(
                              So.dailyGoalDone,
                              textAlign: TextAlign.center,
                              style: AppText.display.copyWith(color: c.gold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              So.dailyGoalBody,
                              textAlign: TextAlign.center,
                              style: AppText.body.copyWith(
                                color: const Color(0xFFF1F5FB),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Flame(size: 64),
                                const SizedBox(width: 10),
                                // Big phone text gets smaller here, never cut.
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${p.streak} ${So.streakDays}',
                                      style: AppText.heading.copyWith(
                                        color: c.gold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TactileButton(
                    label: So.continueBtn,
                    style: TactileStyle.gold,
                    onPressed: () => context.go('/home'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown when hearts run out. This is the only place the Plus offer shows.
class OutOfHeartsScreen extends ConsumerStatefulWidget {
  const OutOfHeartsScreen({super.key});

  @override
  ConsumerState<OutOfHeartsScreen> createState() => _OutOfHeartsScreenState();
}

class _OutOfHeartsScreenState extends ConsumerState<OutOfHeartsScreen> {
  bool _buying = false;

  /// Keeps the wait time right and gives back hearts while the screen is
  /// open, so it never shows "0 hours 0 minutes" with no heart.
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) {
      ref.read(progressProvider.notifier).refillHearts();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _buy() async {
    setState(() => _buying = true);
    final error = await ref.read(progressProvider.notifier).buyHeartRefill();
    if (!mounted) return;
    setState(() => _buying = false);
    if (error == null) {
      ref.read(audioProvider).effect(Sfx.coin);
      return context.go('/home');
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final p = ref.watch(progressProvider);
    final settings = ref.watch(settingsProvider);
    final wait = p.nextHeartAt?.difference(DateTime.now());
    final h = wait == null || wait.isNegative ? 0 : wait.inHours;
    final m = wait == null || wait.isNegative ? 0 : wait.inMinutes % 60;
    final canBuy = p.points >= settings.heartRefillPrice;

    return SoundOnShow(
      sound: Sfx.fail,
      child: Scaffold(
        body: SafeArea(
          child: FillOrScroll(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 160,
                  height: 160,
                  decoration: BoxDecoration(
                    color: c.redSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.favorite_border_rounded,
                    color: c.red,
                    size: 80,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  So.outOfHearts,
                  textAlign: TextAlign.center,
                  style: AppText.title.copyWith(color: c.ink),
                ),
                const SizedBox(height: 8),
                Text.rich(
                  TextSpan(
                    text: '${So.nextHeartIn} ',
                    children: [
                      TextSpan(
                        text: '$h ${So.hours} $m ${So.minutes}',
                        style: TextStyle(color: c.ink),
                      ),
                      TextSpan(text: ' ${So.after}.'),
                    ],
                  ),
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: c.muted),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < p.maxHearts; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          i < p.hearts
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: c.red,
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                _PlusCard(
                  onTap: () async {
                    final ok = await openWhatsApp(
                      settings.whatsappNumber,
                      So.plusMessage,
                    );
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(So.whatsappMissing)),
                      );
                    }
                  },
                ),
                const SizedBox(height: 12),
                TactileButton(
                  label: So.practiceForHeart,
                  // Reviewing 3+ due words gives back a heart.
                  onPressed: () =>
                      context.pushReplacement('/lesson/$reviewLessonId'),
                ),
                const SizedBox(height: 8),
                TactileButton(
                  label:
                      '${So.refillWithPoints} · ${settings.heartRefillPrice} ${So.points}',
                  icon: Icons.favorite_rounded,
                  style: TactileStyle.secondary,
                  onPressed: canBuy && !_buying ? _buy : null,
                ),
                TextButton(
                  onPressed: () => context.go('/home'),
                  child: Text(
                    So.quitNow.toUpperCase(),
                    style: AppText.label.copyWith(color: c.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlusCard extends StatelessWidget {
  const _PlusCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: So.getPlus,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.navy,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(Icons.workspace_premium_rounded, color: c.gold, size: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      So.getPlus,
                      style: AppText.heading.copyWith(color: c.gold),
                    ),
                    Text(
                      So.plusUnlimited,
                      style: AppText.label.copyWith(
                        color: const Color(0xFFF1F5FB),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.gold),
            ],
          ),
        ),
      ),
    );
  }
}
