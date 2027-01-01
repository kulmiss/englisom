import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/l10n/so.dart';
import '../../core/reminders.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text.dart';
import '../../core/whatsapp.dart';
import '../../core/widgets/tactile_button.dart';
import 'legal_links.dart';
import '../../data/app_prefs.dart';
import '../../data/auth.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../../data/sync.dart';

/// Settings (Hagaajinta).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const goals = [10, 20, 30, 40];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final prefs = ref.watch(appPrefsProvider);
    final pn = ref.read(appPrefsProvider.notifier);
    final goal = ref.watch(progressProvider.select((p) => p.dailyGoal));

    return Scaffold(
      appBar: AppBar(title: Text(So.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _Caption(So.dailyGoal),
          Row(
            children: [
              for (final g in goals)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _Choice(
                      top: '$g',
                      bottom: So.pointsShort,
                      selected: g == goal,
                      onTap: () =>
                          ref.read(progressProvider.notifier).setDailyGoal(g),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _Caption(So.darkMode),
          Row(
            children: [
              for (final (m, label) in [
                (ThemeMode.system, So.followPhone),
                (ThemeMode.light, So.light),
                (ThemeMode.dark, So.dark),
              ])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: _Choice(
                      top: label,
                      selected: prefs.themeMode == m,
                      onTap: () => pn.setThemeMode(m),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          _Group(
            children: [
              _Row(
                title: So.reminder,
                subtitle: prefs.reminder.format(context),
                trailing: Icon(Icons.chevron_right_rounded, color: c.muted),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: prefs.reminder,
                  );
                  if (t != null) pn.setReminder(t);
                },
              ),
              _SwitchRow(
                title: So.remindersOn,
                subtitle: So.remindersOnBody,
                value: prefs.remindersOn,
                onChanged: (v) {
                  pn.setRemindersOn(v);
                  if (v) ref.read(remindersProvider).askPermission();
                },
              ),
              _Row(
                title: So.placementTitle,
                subtitle: So.placementCardBody,
                trailing: Icon(Icons.chevron_right_rounded, color: c.muted),
                onTap: () => context.push('/placement'),
              ),
              _SwitchRow(
                title: So.sounds,
                subtitle: So.soundsBody,
                value: prefs.sounds,
                onChanged: pn.setSounds,
              ),
              _SwitchRow(
                title: So.haptics,
                subtitle: So.hapticsBody,
                value: prefs.haptics,
                onChanged: pn.setHaptics,
              ),
              _SwitchRow(
                title: So.autoplay,
                value: prefs.autoplayAudio,
                onChanged: pn.setAutoplay,
              ),
              _SwitchRow(
                title: So.wifiOnly,
                value: prefs.wifiOnlyDownloads,
                onChanged: pn.setWifiOnly,
              ),
            ],
          ),
          const SizedBox(height: 20),
          _Group(
            children: [
              _Row(
                title: So.support,
                trailing: Icon(Icons.chat_outlined, color: c.success),
                onTap: () async {
                  final ok = await openWhatsApp(
                    ref.read(settingsProvider).whatsappNumber,
                    'Asc,',
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(So.whatsappMissing)));
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 32),
          TactileButton(
            label: So.logout,
            style: TactileStyle.secondary,
            onPressed: () => _logout(context, ref),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _deleteAccount(context),
            child: Text(
              So.deleteAccount,
              style: AppText.label.copyWith(color: c.red),
            ),
          ),
          LegalLinks(color: c.muted),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final unsynced = ref.read(syncProvider).pending > 0;
    if (unsynced) {
      final go = await _confirm(
        context,
        title: So.logoutUnsynced,
        body: So.logoutUnsyncedBody,
        confirm: So.logoutAnyway,
      );
      if (go != true) return;
    }
    await ref.read(authProvider).signOut();
    if (context.mounted) context.go('/sign-in');
  }

  Future<void> _deleteAccount(BuildContext context) async {
    final go = await _confirm(
      context,
      title: So.deleteTitle,
      body: So.deleteBody,
      confirm: So.deleteSend,
    );
    if (go == true && context.mounted) {
      // Goes to the admin inbox, who approves it (sent when online).
      final sync = ProviderScope.containerOf(context)
          .read(syncProvider.notifier);
      sync.recordCall('POST', '/me/deletion-request', {});
      sync.sync();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(So.deleteSent)));
    }
  }

  Future<bool?> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String confirm,
  }) {
    final c = context.colors;
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheet) => SafeArea(
        // Scrolls instead of overflowing on small phones with big text.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: AppText.heading.copyWith(color: c.ink)),
              const SizedBox(height: 6),
              Text(body, style: AppText.body.copyWith(color: c.muted)),
              const SizedBox(height: 24),
              TactileButton(
                label: So.cancel,
                onPressed: () => Navigator.of(sheet).pop(false),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(true),
                child: Text(
                  confirm.toUpperCase(),
                  style: AppText.label.copyWith(color: c.red),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(
      text.toUpperCase(),
      style: AppText.caption.copyWith(color: context.colors.muted),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.top,
    required this.selected,
    required this.onTap,
    this.bottom,
  });

  final String top;
  final String? bottom;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.primary : c.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  top,
                  style: AppText.stat.copyWith(
                    color: selected ? c.primary : c.ink,
                  ),
                ),
              ),
              if (bottom != null)
                Text(
                  bottom!,
                  style: AppText.caption.copyWith(
                    color: selected ? c.primary : c.muted,
                    letterSpacing: 0,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, color: c.border),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, this.subtitle, this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: AppText.body.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppText.label.copyWith(color: c.muted),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MergeSemantics(
      child: _Row(
        title: title,
        subtitle: subtitle,
        onTap: () => onChanged(!value),
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: c.success,
          activeThumbColor: Colors.white,
        ),
      ),
    );
  }
}
