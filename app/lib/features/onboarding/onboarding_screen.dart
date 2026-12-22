import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/reminders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/widgets/geelo.dart';
import '../../core/widgets/tactile_button.dart';
import '../../data/app_prefs.dart';
import '../../data/progress.dart';
import '../lesson/widgets.dart';

/// Onboarding: learning reason, daily goal, reminder time and level.
/// Sign-in comes after (its own screen).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  String? _reason;
  int _goalIndex = 1;
  int _reminderIndex = 3;
  int? _level;

  /// Minutes a day and the points goal they mean (the server counts points).
  static const _minutes = [5, 10, 15, 20];
  static const _points = [10, 20, 30, 40];

  /// Reminder choices. None at night.
  static const _times = [
    TimeOfDay(hour: 7, minute: 0),
    TimeOfDay(hour: 12, minute: 0),
    TimeOfDay(hour: 17, minute: 0),
    TimeOfDay(hour: 20, minute: 0),
  ];

  static const _steps = 4;

  bool get _canGo => switch (_step) {
    0 => _reason != null,
    3 => _level != null,
    _ => true,
  };

  void _next() {
    if (_step < _steps - 1) {
      setState(() => _step++);
      return;
    }
    final prefs = ref.read(appPrefsProvider.notifier);
    prefs.setLearningReason(_reason!);
    prefs.setReminder(_times[_reminderIndex]);
    // Android 13+ asks once to allow the daily reminder.
    ref.read(remindersProvider).askPermission();
    prefs.setSelfLevel(_level ?? 0);
    prefs.setOnboarded(true);
    ref
        .read(progressProvider.notifier)
        .setDailyGoal(_points[_goalIndex], send: false);
    context.go('/sign-in');
  }

  void _back() {
    if (_step == 0) {
      context.go('/welcome');
    } else {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (String question, List<Widget> options) = switch (_step) {
      0 => (
        So.whyLearn,
        [
          for (final e in So.reasons.entries)
            _Option(
              text: e.value,
              selected: _reason == e.key,
              onTap: () => setState(() => _reason = e.key),
            ),
        ],
      ),
      1 => (
        So.howMuchDaily,
        [
          for (var i = 0; i < _minutes.length; i++)
            _Option(
              text: '${_minutes[i]} ${So.minutesShort}',
              trailing: So.goalLevels[i],
              selected: _goalIndex == i,
              onTap: () => setState(() => _goalIndex = i),
            ),
        ],
      ),
      2 => (
        So.whenRemind,
        [
          for (var i = 0; i < _times.length; i++)
            _Option(
              text: _times[i].format(context),
              selected: _reminderIndex == i,
              onTap: () => setState(() => _reminderIndex = i),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              So.reminderHint,
              style: AppText.label.copyWith(color: c.muted),
            ),
          ),
        ],
      ),
      _ => (
        So.howMuchEnglish,
        [
          for (var i = 0; i < So.levelsSelf.length; i++)
            _Option(
              text: So.levelsSelf[i],
              leading: _Bars(filled: i + 1),
              selected: _level == i,
              onTap: () => setState(() => _level = i),
            ),
          if (_level != null && _level! > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                So.placementLater,
                style: AppText.label.copyWith(color: c.muted),
              ),
            ),
        ],
      ),
    };

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Dib u noqo',
                      onPressed: _back,
                      icon: Icon(Icons.arrow_back_rounded, color: c.muted),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: (_step + 1) / (_steps + 1),
                          minHeight: 14,
                          color: c.primary,
                          backgroundColor: c.track,
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(12, 20, 0, 16),
                    children: [
                      Row(
                        children: [
                          const Geelo(size: 90),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: c.border),
                              ),
                              child: Text(
                                question,
                                style: AppText.heading.copyWith(
                                  color: c.ink,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      for (final o in options)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: o,
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: TactileButton(
                    label: So.continueBtn,
                    onPressed: _canGo ? _next : null,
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

class _Option extends StatelessWidget {
  const _Option({
    required this.text,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.leading,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final String? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      label: text,
      excludeSemantics: true,
      child: AnswerTile(
        selected: selected,
        onTap: onTap,
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 14)],
            Expanded(
              child: Text(
                text,
                style: AppText.heading.copyWith(
                  color: selected ? c.primary : c.ink,
                  fontSize: 18,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: AppText.label.copyWith(
                  color: selected ? c.primary : c.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.filled});
  final int filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 5,
            height: 8.0 + i * 4,
            margin: const EdgeInsets.only(right: 3),
            decoration: BoxDecoration(
              color: i < filled ? c.primary : c.track,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ],
    );
  }
}
