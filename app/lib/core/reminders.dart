import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/timezone.dart' as tz;

import 'l10n/so.dart';

/// How many days of reminders are planned ahead. The app plans them again
/// each time it opens, so a learner who stops for a while still gets a
/// week of reminders, then they stop (no endless nagging).
const reminderDays = 7;

/// The times for the next reminders, at [time] each day, starting today.
/// Today is skipped if the learner already studied, or the time has passed.
List<DateTime> reminderTimes({
  required DateTime now,
  required TimeOfDay time,
  required bool studiedToday,
}) => [
  for (var i = 0; i < reminderDays; i++)
    DateTime(now.year, now.month, now.day + i, time.hour, time.minute),
].where((t) => t.isAfter(now) && !(studiedToday && _sameDay(t, now))).toList();

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Daily study reminders, shown by the phone itself (no internet needed).
abstract class Reminders {
  /// Asks to show notifications (Android 13+). True when allowed.
  Future<bool> askPermission();

  /// Replaces all planned reminders. With [on] false, removes them.
  Future<void> plan({
    required bool on,
    required TimeOfDay time,
    required bool studiedToday,
  });
}

/// Used in tests and before the app is set up: does nothing.
class NoReminders implements Reminders {
  const NoReminders();
  @override
  Future<bool> askPermission() async => false;
  @override
  Future<void> plan({
    required bool on,
    required TimeOfDay time,
    required bool studiedToday,
  }) async {}
}

class PhoneReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  Future<void> _setUp() => _ready ??= () async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
    );
  }();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> askPermission() async {
    try {
      await _setUp();
      return await _android?.requestNotificationsPermission() ?? false;
    } catch (_) {
      return false;
    }
  }

  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'daily_reminder',
      So.reminder,
      channelDescription: So.reminderHint,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
  );

  @override
  Future<void> plan({
    required bool on,
    required TimeOfDay time,
    required bool studiedToday,
  }) async {
    try {
      await _setUp();
      await _plugin.cancelAllPendingNotifications();
      if (!on) return;
      final times = reminderTimes(
        now: DateTime.now(),
        time: time,
        studiedToday: studiedToday,
      );
      for (final t in times) {
        // A different friendly message each day.
        final msg = So.reminderMessages[t.day % So.reminderMessages.length];
        await _plugin.zonedSchedule(
          id: 100 + t.day,
          title: msg.$1,
          body: msg.$2,
          // [t] is local phone time; the plugin only needs the moment.
          scheduledDate: tz.TZDateTime.from(t, tz.UTC),
          notificationDetails: _details,
          // Inexact: no special alarm permission, and kinder to the battery.
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (_) {
      // Reminders are a nice extra; they must never break the app.
    }
  }
}

/// Set in main() to [PhoneReminders]. Tests keep [NoReminders].
final remindersProvider = Provider<Reminders>((ref) => const NoReminders());
