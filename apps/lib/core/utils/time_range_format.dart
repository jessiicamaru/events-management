import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// "7:00 PM - 1:00 AM", in local time — how every card and list in the app writes when a
/// session runs, personal or squad. An end on a later day than the start gets
/// [nextDayLabel] after it, so "7:00 PM - 1:00 PM" never reads as ending before it began.
String formatTimeRange(DateTime start, DateTime end, {required String nextDayLabel}) {
  final localStart = start.toLocal();
  final localEnd = end.toLocal();
  final text = '${DateFormat.jm().format(localStart)} - ${DateFormat.jm().format(localEnd)}';
  return DateUtils.isSameDay(localStart, localEnd) ? text : '$text $nextDayLabel';
}
