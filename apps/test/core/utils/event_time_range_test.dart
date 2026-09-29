import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/utils/event_time_range.dart';
import 'package:habit_tracker/core/utils/time_range_format.dart';
import 'package:habit_tracker/features/calendar/presentation/calendar_screen.dart';

void main() {
  final day = DateTime(2026, 9, 29);

  group('EventTimeRange', () {
    test('an end before the start runs past midnight into the next day', () {
      final range = EventTimeRange.of(day, const TimeOfDay(hour: 19, minute: 0), const TimeOfDay(hour: 1, minute: 0));

      expect(range.start, DateTime(2026, 9, 29, 19));
      expect(range.end, DateTime(2026, 9, 30, 1), reason: 'not 01:00 the same day, and not start + 1 hour');
      expect(range.length, const Duration(hours: 6));
      expect(range.endsNextDay, isTrue);
      expect(range.isEmpty, isFalse);
    });

    test('an end after the start stays on the same day', () {
      final range = EventTimeRange.of(day, const TimeOfDay(hour: 6, minute: 0), const TimeOfDay(hour: 6, minute: 45));

      expect(range.end, DateTime(2026, 9, 29, 6, 45));
      expect(range.endsNextDay, isFalse);
    });

    test('just across midnight is still the next day', () {
      final range = EventTimeRange.of(day, const TimeOfDay(hour: 23, minute: 30), const TimeOfDay(hour: 0, minute: 30));

      expect(range.end, DateTime(2026, 9, 30, 0, 30));
      expect(range.length, const Duration(hours: 1));
    });

    test('the same time twice is no session, not a whole day', () {
      final range = EventTimeRange.of(day, const TimeOfDay(hour: 19, minute: 0), const TimeOfDay(hour: 19, minute: 0));

      expect(range.isEmpty, isTrue);
    });
  });

  group('how a session\'s times are written', () {
    // Built with the same formatter: intl puts a narrow no-break space before "PM".
    String jm(DateTime t) => DateFormat.jm().format(t);

    test('the same day, plainly', () {
      final start = DateTime(2026, 9, 29, 17, 30);
      final end = DateTime(2026, 9, 29, 18, 30);

      expect(formatTimeRange(start, end, nextDayLabel: '+1 day'), '${jm(start)} - ${jm(end)}');
    });

    test('an end on the next day says so', () {
      final start = DateTime(2026, 9, 29, 19);
      final end = DateTime(2026, 9, 30, 13);

      expect(formatTimeRange(start, end, nextDayLabel: '+1 day'), '${jm(start)} - ${jm(end)} +1 day');
    });
  });

  group('where a new event starts by default', () {
    // Tuesday 29 September 2026, 18:24.
    final now = DateTime(2026, 9, 29, 18, 24);
    List<DateTime> week(DateTime monday) => [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))];

    test('today, at the next full hour, when today is on screen', () {
      expect(defaultNewEventStart(week(DateTime(2026, 9, 28)), now), DateTime(2026, 9, 29, 19),
          reason: 'it used to be Thursday, the middle day of the week, at midnight');
    });

    test('the middle day shown, at that hour, when the user has browsed away', () {
      expect(defaultNewEventStart(week(DateTime(2026, 10, 26)), now), DateTime(2026, 10, 29, 19));
    });

    test('tomorrow at midnight, late in the evening', () {
      expect(defaultNewEventStart(week(DateTime(2026, 9, 28)), DateTime(2026, 9, 29, 23, 30)), DateTime(2026, 9, 30));
    });

    test('the next hour, before the calendar has said what it shows', () {
      expect(defaultNewEventStart(const [], now), DateTime(2026, 9, 29, 19));
    });
  });
}
