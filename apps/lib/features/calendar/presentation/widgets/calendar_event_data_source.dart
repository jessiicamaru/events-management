import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_model.dart';
import 'package:habit_tracker/features/calendar/domain/event_occurrence.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_model.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';

/// The calendar's appointments: the user's own events ([EventModel]) and the sessions of
/// their squads' calendars ([SquadSession]). A squad session comes already expanded from the
/// server, so it carries no repeat rule here.
class EventDataSource extends CalendarDataSource {
  final List<HabitModel> habits;
  final ShadThemeData theme;
  final String? currentUserId;
  final AppTranslations translations;

  EventDataSource(
    List<Object> source, 
    this.habits, 
    this.theme, 
    this.currentUserId,
    this.translations,
  ) {
    appointments = source;

    for (final event in source.whereType<EventModel>()) {
      final parentId = event.parentEventId;
      final day = event.exceptionDate;
      if (parentId == null || day == null) continue;

      _splitOffDays.putIfAbsent(parentId, () => []).add(day.toLocal());
    }
  }

  /// For each series, the days that have their own event.
  ///
  /// The calendar draws a series' days itself, from its repeat rule, and hides only the
  /// dates in its exception list. A day split off locally — by a ticked task or a
  /// finished session — is deliberately *not* in that list (it would be pushed to Google
  /// and cancel the day there), so without this it would be drawn twice: the series' day
  /// and the day's own event.
  final Map<String, List<DateTime>> _splitOffDays = {};

  @override
  DateTime getStartTime(int index) => switch (appointments![index]) {
        SquadSession s => s.startTime.toLocal(),
        final e => (e as EventModel).startTime.toLocal(),
      };

  @override
  DateTime getEndTime(int index) => switch (appointments![index]) {
        SquadSession s => s.endTime.toLocal(),
        final e => (e as EventModel).endTime.toLocal(),
      };

  @override
  String getSubject(int index) => switch (appointments![index]) {
        SquadSession s => s.title,
        final e => (e as EventModel).title,
      };

  @override
  Color getColor(int index) {
    final appointment = appointments![index];
    if (appointment is SquadSession) return SquadCalendarStyle.colorOf(appointment.squadId);
    final event = appointment as EventModel;
    final isPersonal = event.userId == currentUserId;
    
    // Dim the color slightly for squad events to distinguish them
    if (event.id == AppConstants.hoverPreviewEventId) {
      return theme.colorScheme.primary.withValues(alpha: 0.5);
    }
    
    // A series is drawn with the series row's colour on every day. Its flag says nothing
    // about a single day — done days have their own event, drawn separately.
    if (event.isCompleted && !event.isSeriesOccurrence) {
      return isPersonal 
          ? const Color(0xFF10B981) // Emerald 500
          : const Color(0xFF10B981).withValues(alpha: 0.6); // Dimmer Emerald
    }

    // Uncompleted events
    return isPersonal
        ? theme.colorScheme.primary
        : theme.colorScheme.primary.withValues(alpha: 0.6);
  }

  /// A squad session's id names its day: every day of a series shares the event's id.
  @override
  Object? getId(int index) => switch (appointments![index]) {
        SquadSession s => s.key,
        final e => (e as EventModel).id,
      };

  @override
  String? getRecurrenceRule(int index) => switch (appointments![index]) {
        SquadSession _ => null,
        final e => (e as EventModel).recurrenceRule,
      };

  @override
  List<DateTime>? getRecurrenceExceptionDates(int index) {
    final appointment = appointments![index];
    if (appointment is SquadSession) return null;
    final event = appointment as EventModel;
    final exceptions = <DateTime>[...?_splitOffDays[event.id]];

    final stored = event.recurrenceExceptionDates;
    if (stored != null && stored.isNotEmpty) {
      for (final raw in stored.split(',')) {
        final parsed = DateTime.tryParse(raw.trim());
        if (parsed != null) exceptions.add(parsed.toLocal());
      }
    }

    return exceptions.isEmpty ? null : exceptions;
  }

  @override
  Object? convertAppointmentToObject(Object? customData, Appointment appointment) {
    // Not moved by dragging: a squad session keeps its time until someone edits the event.
    if (customData is SquadSession) return customData;
    if (customData is EventModel) {
      final day = customData.copyWith(
        startTime: appointment.startTime.toUtc(),
        endTime: appointment.endTime.toUtc(),
      );

      // Same rule as EventOccurrenceExpander: a day of a series starts undone.
      return day.isSeriesOccurrence
          ? day.copyWith(isCompleted: false, actualDuration: null)
          : day;
    }
    return super.convertAppointmentToObject(customData, appointment);
  }

  @override
  bool isAllDay(int index) => false;
}
