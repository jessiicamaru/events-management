import 'package:flutter/material.dart';

/// A session picked as a day and two times of day, as both event forms ask for it.
///
/// An end earlier than the start means the session runs past midnight — 19:00 to 01:00
/// ends at 01:00 the next day. The personal form used to read that end as 01:00 the
/// same day, before the start, and quietly replaced it with start + 1 hour; the squad form
/// refused it outright. Both now ask this one place.
class EventTimeRange {
  const EventTimeRange._(this.start, this.end);

  factory EventTimeRange.of(DateTime day, TimeOfDay startTime, TimeOfDay endTime) {
    final start = DateTime(day.year, day.month, day.day, startTime.hour, startTime.minute);
    var end = DateTime(day.year, day.month, day.day, endTime.hour, endTime.minute);
    if (end.isBefore(start)) end = end.add(const Duration(days: 1));
    return EventTimeRange._(start, end);
  }

  final DateTime start;
  final DateTime end;

  /// The end falls on the day after the start, which the forms show next to the end time.
  bool get endsNextDay => !DateUtils.isSameDay(start, end);

  /// Equal times make no session; the forms refuse it rather than guess a length.
  bool get isEmpty => !end.isAfter(start);

  Duration get length => end.difference(start);
}
