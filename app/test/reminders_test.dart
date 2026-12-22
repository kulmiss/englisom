import 'package:englisom/core/reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const eight = TimeOfDay(hour: 20, minute: 0);

  test('plans a week of reminders, starting today before the time', () {
    final t = reminderTimes(
      now: DateTime(2026, 12, 21, 9),
      time: eight,
      studiedToday: false,
    );
    expect(t, hasLength(reminderDays));
    expect(t.first, DateTime(2026, 12, 21, 20));
    expect(t.last, DateTime(2026, 12, 27, 20));
  });

  test('no reminder today after studying, or after the time passed', () {
    final studied = reminderTimes(
      now: DateTime(2026, 12, 21, 9),
      time: eight,
      studiedToday: true,
    );
    expect(studied.first, DateTime(2026, 12, 22, 20));

    final late = reminderTimes(
      now: DateTime(2026, 12, 21, 21),
      time: eight,
      studiedToday: false,
    );
    expect(late.first, DateTime(2026, 12, 22, 20));
    expect(late, hasLength(reminderDays - 1));
  });

  test('a week of reminders crosses the month end', () {
    final t = reminderTimes(
      now: DateTime(2026, 12, 30, 7),
      time: eight,
      studiedToday: false,
    );
    expect(t.map((d) => d.day), [30, 31, 1, 2, 3, 4, 5]);
  });
}
