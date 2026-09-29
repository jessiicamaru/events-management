import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:syncfusion_flutter_calendar/calendar.dart';
import 'package:habit_tracker/core/localization/locale_provider.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_model.dart';
import 'package:habit_tracker/features/calendar/presentation/events_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/calendar_event_data_source.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/calendar_source_filters.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/calendar_workspace.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_calendar_style.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/squad_sessions_provider.dart';
import '../../test_utils.dart';
import 'fake_squad_calendar_api.dart';

void main() {
  group('reading a session', () {
    test('files it under its local day, and keeps its times in UTC', () {
      final s = SquadSession.fromJson({
        'eventId': 'e1',
        'squadId': 's1',
        'squadName': 'Chạy sáng',
        'title': 'Chạy bộ nhóm',
        'start': '2026-09-27T23:00:00Z',
        'end': '2026-09-27T23:45:00Z',
        'occurrenceDate': '2026-09-28',
        'recurrenceRule': 'RRULE:FREQ=DAILY',
        'createdByUserId': 'u1',
        'createdByName': 'Minh',
        'canManage': true,
        'checkedIn': true,
        'doneBy': [
          {'userId': 'u1', 'name': 'Minh'},
        ],
        'memberCount': 3,
        'reminderMinutesBefore': [15],
      });

      expect(s.startTime, DateTime.utc(2026, 9, 27, 23));
      expect(s.occurrenceDate, DateTime(2026, 9, 28));
      expect(s.occurrenceDateText(), '2026-09-28');
      expect(s.key, 'e1@2026-09-28', reason: 'every day of a series shares the event id');
      expect(s.doneBy.single.name, 'Minh');
      expect(s.repeats, isTrue);
    });

    test('carries its tasks, with who ticked each', () {
      final s = SquadSession.fromJson({
        'eventId': 'e1',
        'squadId': 's1',
        'squadName': 'Chạy sáng',
        'title': 'Chạy',
        'start': '2026-09-27T23:00:00Z',
        'end': '2026-09-27T23:45:00Z',
        'occurrenceDate': '2026-09-28',
        'createdByUserId': 'u1',
        'memberCount': 3,
        'tasks': [
          {
            'id': 't1',
            'title': 'Khởi động',
            'description': 'Xoay khớp',
            'priority': 2,
            'estimatedMinutes': 10,
            'done': true,
            'doneBy': [
              {'userId': 'u1', 'name': 'Minh'},
            ],
          },
          {'id': 't2', 'title': 'Giãn cơ', 'done': false, 'doneBy': <Object>[]},
        ],
      });

      expect(s.tasks.map((t) => t.title), ['Khởi động', 'Giãn cơ']);
      expect(s.tasks.first.done, isTrue);
      expect(s.tasks.first.doneBy.single.name, 'Minh');
      expect((s.tasks.first.description, s.tasks.first.priority, s.tasks.first.estimatedMinutes),
          ('Xoay khớp', TaskPriority.high, 10));
      expect(s.tasks.last.priority, TaskPriority.medium, reason: 'none sent reads as a personal task\'s default');
    });

    test('a session can be checked in from its own day on', () {
      final s = FakeSquadCalendarApi.session(day: DateTime(2026, 9, 28));

      expect(s.hasStarted(DateTime(2026, 9, 27, 23, 59)), isFalse);
      expect(s.hasStarted(DateTime(2026, 9, 28, 0, 1)), isTrue);
      expect(s.hasStarted(DateTime(2026, 10, 2)), isTrue);
    });

    test('reads whether the server still takes a check-in, taking one as open when it says nothing', () {
      Map<String, dynamic> json([bool? open]) => {
            'eventId': 'e1',
            'squadId': 's1',
            'squadName': 'Chạy sáng',
            'title': 'Chạy',
            'start': '2026-09-19T23:00:00Z',
            'end': '2026-09-19T23:45:00Z',
            'occurrenceDate': '2026-09-20',
            'createdByUserId': 'u1',
            'memberCount': 2,
            'checkInOpen': ?open,
          };

      expect(SquadSession.fromJson(json(false)).checkInOpen, isFalse);
      expect(SquadSession.fromJson(json(false)).copyWith(checkedIn: true).checkInOpen, isFalse);
      expect(SquadSession.fromJson(json()).checkInOpen, isTrue);
    });
  });

  group('a draft', () {
    final start = DateTime(2026, 9, 29, 6); // a Tuesday

    test('writes only the two repeat shapes the server takes', () {
      expect(SquadEventDraft(title: 'x', startTime: start, endTime: start).recurrenceRule, isNull);
      expect(
        SquadEventDraft(title: 'x', startTime: start, endTime: start, repeat: SquadEventRepeat.daily).recurrenceRule,
        'RRULE:FREQ=DAILY',
      );
      expect(
        SquadEventDraft(title: 'x', startTime: start, endTime: start, repeat: SquadEventRepeat.weekly, weekdays: {5, 2})
            .recurrenceRule,
        'RRULE:FREQ=WEEKLY;BYDAY=TU,FR',
      );
    });

    test('weekly with no day picked repeats on the start\'s own weekday', () {
      expect(
        SquadEventDraft(title: 'x', startTime: start, endTime: start, repeat: SquadEventRepeat.weekly).recurrenceRule,
        'RRULE:FREQ=WEEKLY;BYDAY=TU',
      );
    });

    test('reads the weekdays back from a stored rule', () {
      expect(SquadEventDraft.weekdaysOf('RRULE:FREQ=WEEKLY;BYDAY=MO,TH'), {1, 4});
      expect(SquadEventDraft.weekdaysOf('RRULE:FREQ=DAILY'), isEmpty);
    });

    test('sends its whole task list, keeping the ids of tasks it already had', () {
      final draft = SquadEventDraft(
        title: 'x',
        startTime: start,
        endTime: start,
        tasks: const [
          SquadTaskDraft(id: 't1', title: ' Khởi động ', description: 'Xoay khớp', priority: TaskPriority.low, estimatedMinutes: 10),
          SquadTaskDraft(title: 'Giãn cơ', priority: TaskPriority.high),
        ],
      );

      expect(draft.toJson()['tasks'], [
        {'id': 't1', 'title': 'Khởi động', 'description': 'Xoay khớp', 'priority': 0, 'estimatedMinutes': 10},
        {'id': null, 'title': 'Giãn cơ', 'description': null, 'priority': 2, 'estimatedMinutes': null},
      ], reason: 'difficulty goes as the number the server stores, as a personal task\'s does');
    });

    test('sends its category, or none', () {
      expect(SquadEventDraft(title: 'x', startTime: start, endTime: start, categoryId: 'c1').toJson()['categoryId'], 'c1');
      expect(SquadEventDraft(title: 'x', startTime: start, endTime: start).toJson()['categoryId'], isNull);
    });

    test('sends UTC times, a trimmed title, and the squad only when creating', () {
      final draft = SquadEventDraft(title: '  Chạy ', startTime: start, endTime: start.add(const Duration(hours: 1)));

      expect(draft.toJson(squadId: 's1'), containsPair('squadId', 's1'));
      expect(draft.toJson().containsKey('squadId'), isFalse);
      expect(draft.toJson()['title'], 'Chạy');
      expect(draft.toJson()['startTime'], start.toUtc().toIso8601String());
    });
  });

  group('the range asked for', () {
    final now = DateTime(2026, 9, 28, 14);

    test('is what the calendar shows', () {
      final shown = CalendarViewRange(DateTime(2026, 9, 1), DateTime(2026, 10, 12));

      expect(squadSessionsRange(shown, now), shown);
    });

    test('is never wider than the server answers', () {
      final range = squadSessionsRange(CalendarViewRange(DateTime(2026, 1, 1), DateTime(2026, 12, 31)), now);

      expect(range.endTime.difference(range.startTime).inDays, 62);
    });
  });

  group('what the calendar draws', () {
    final mine = EventModel(id: 'mine', title: 'Đọc sách', habitId: '', userId: 'me', startTime: DateTime(2026, 9, 28, 20), endTime: DateTime(2026, 9, 28, 21));
    final session = FakeSquadCalendarApi.session();

    List<Object> draw(CalendarSourceFilter filter) => calendarAppointments(
          events: [mine],
          squadSessions: [session],
          filter: filter,
          currentUserId: 'me',
        );

    test('"All" shows the user\'s events and their squads\' sessions', () {
      expect(draw(CalendarSourceFilter.all), [mine, session]);
    });

    test('"Squads" shows the squads\' calendars — it used to show nothing at all', () {
      expect(draw(CalendarSourceFilter.squads), [session]);
    });

    test('"Personal" leaves the squads out', () {
      expect(draw(CalendarSourceFilter.personal), [mine]);
    });
  });

  group('the calendar\'s data source', () {
    final session = FakeSquadCalendarApi.session(squadId: 'squad-7');
    final source = EventDataSource([session], const [], ShadThemeData(), 'me', AppTranslations(AppLocale.en));

    test('draws a squad session at its own time, in its squad\'s colour, with no repeat rule', () {
      expect(source.getStartTime(0), session.startTime.toLocal());
      expect(source.getSubject(0), 'Chạy bộ nhóm');
      expect(source.getColor(0), SquadCalendarStyle.colorOf('squad-7'));
      expect(source.getRecurrenceRule(0), isNull, reason: 'the server already expanded the series');
      expect(source.getId(0), session.key);
    });

    test('does not move a squad session when it is dragged', () {
      expect(source.convertAppointmentToObject(session, Appointment(startTime: DateTime(2030), endTime: DateTime(2030))), same(session));
    });
  });

  test('a squad keeps its colour, and two squads can tell theirs apart', () {
    expect(SquadCalendarStyle.colorOf('squad-1'), SquadCalendarStyle.colorOf('squad-1'));
    expect(SquadCalendarStyle.colorOf('a'), isNot(SquadCalendarStyle.colorOf('b')));
  });

  group('changing a squad calendar', () {
    late FakeSquadCalendarApi api;
    late ProviderContainer container;

    setUp(() {
      api = FakeSquadCalendarApi(sessions: [FakeSquadCalendarApi.session()]);
      container = ProviderContainer(overrides: [
        ...commonTestOverrides,
        ...signedInOverrides,
        apiServiceProvider.overrideWithValue(api),
        signalrConnectionProvider.overrideWith(NoSignalr.new),
      ]);
      addTearDown(container.dispose);
    });

    test('a check-in reloads every view of the calendar and returns the XP it granted', () async {
      final sub = container.listen(squadSessionsProvider, (_, _) {});
      addTearDown(sub.close);
      await container.read(squadSessionsProvider.future);

      final xp = await container.read(squadCalendarActionsProvider).checkIn(FakeSquadCalendarApi.session());
      await container.read(squadSessionsProvider.future);

      expect(xp, 10);
      expect(api.calls, ['fetch', 'checkIn:run:2026-09-28', 'fetch']);
    });

    test('deleting one day names the day; deleting the event does not', () async {
      final actions = container.read(squadCalendarActionsProvider);

      await actions.delete(FakeSquadCalendarApi.session(), onlyThisDay: true);
      await actions.delete(FakeSquadCalendarApi.session(), onlyThisDay: false);

      expect(api.calls, ['delete:run:2026-09-28', 'delete:run']);
    });
  });
}
