import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:habit_tracker/core/providers/shared_preferences_provider.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/core/widgets/details_sheet.dart';
import 'package:habit_tracker/features/calendar/models/event_category.dart';
import 'package:habit_tracker/features/calendar/presentation/widgets/task_checklist.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_event_sheet.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_session_card.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_session_sheet.dart';
import 'package:habit_tracker/features/squad_calendar/presentation/widgets/squad_upcoming_section.dart';
import '../../test_utils.dart';
import 'fake_squad_calendar_api.dart';

/// 14:00 on Monday 28 September 2026.
final _now = DateTime(2026, 9, 28, 14);

void main() {
  late FakeSquadCalendarApi api;
  late SharedPreferences prefs;

  setUp(() async {
    api = FakeSquadCalendarApi();
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  /// "6:00 AM - 6:45 AM", as the app writes it: intl puts a narrow no-break space before "AM".
  String times(DateTime start, DateTime end) => '${DateFormat.jm().format(start)} - ${DateFormat.jm().format(end)}';

  /// [child] in the app's shell, or a button that opens it with [open].
  Future<void> pump(WidgetTester tester, {Widget? child, void Function(BuildContext)? open}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...commonTestOverrides,
        ...signedInOverrides,
        apiServiceProvider.overrideWithValue(api),
        signalrConnectionProvider.overrideWith(NoSignalr.new),
        // The event form takes its header colour from the app's settings.
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: ShadApp(
        home: Scaffold(
          body: child ??
              Builder(builder: (context) => Center(child: ShadButton(onPressed: () => open!(context), child: const Text('open')))),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    if (open != null) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> openSession(WidgetTester tester, SquadSession session) =>
      pump(tester, open: (context) => showSquadSessionSheet(context, session));

  group('on the calendar', () {
    testWidgets('a squad session names its squad, and how many have done it', (tester) async {
      await pump(tester,
          child: SizedBox(
            width: 200,
            height: 60,
            child: SquadSessionCard(
              session: FakeSquadCalendarApi.session(
                doneBy: const [SquadSessionMember(userId: 'u', name: 'Minh')],
              ),
            ),
          ));

      expect(find.text('Chạy bộ nhóm'), findsOneWidget);
      expect(find.text('Chạy sáng'), findsOneWidget, reason: 'the squad badge');
      expect(find.text('1/3 done'), findsOneWidget);
      expect(find.text(times(DateTime(2026, 9, 28, 6), DateTime(2026, 9, 28, 6, 45))), findsOneWidget,
          reason: 'its times, written as the personal cards write theirs');
    });

    testWidgets('a session past midnight says it ends the next day', (tester) async {
      final session = FakeSquadCalendarApi.session();
      final night = SquadSession(
        eventId: 'night',
        squadId: session.squadId,
        squadName: session.squadName,
        title: 'Trực đêm',
        startTime: DateTime(2026, 9, 29, 19).toUtc(),
        endTime: DateTime(2026, 9, 30, 13).toUtc(),
        occurrenceDate: DateTime(2026, 9, 29),
        createdByUserId: 'member',
        canManage: false,
        checkedIn: false,
        memberCount: 2,
      );
      await pump(tester, child: SizedBox(width: 240, height: 80, child: SquadSessionCard(session: night)));

      expect(find.text('${times(DateTime(2026, 9, 29, 19), DateTime(2026, 9, 30, 13))} +1 day'), findsOneWidget,
          reason: 'the squad screen showed "19:00–13:00", as if it ended before it began');
    });
  });

  group('a session\'s details', () {
    testWidgets('slide up with the same fields as a personal event\'s', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session());

        expect(find.byType(DetailsSheet), findsOneWidget, reason: 'a panel from the bottom, not a dialog');
        final screen = tester.getSize(find.byType(Scaffold).first);
        expect(tester.getRect(find.byType(DetailsSheet)).bottom, closeTo(screen.height, 1), reason: 'anchored to the bottom');
        for (final field in ['Date', 'Time', 'Repeat', 'Added by', 'Status', 'Close']) {
          expect(find.text(field), findsOneWidget, reason: field);
        }
        expect(find.text('Monday, Sep 28, 2026'), findsOneWidget);
        expect(find.text('0/3 done'), findsOneWidget);
      });
    });

    testWidgets('lists its tasks in the personal panel\'s checklist, each ticked by the member for themselves',
        (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(
          tester,
          FakeSquadCalendarApi.session(tasks: const [
            SquadSessionTask(id: 't1', title: 'Khởi động', done: false, description: 'Xoay khớp', estimatedMinutes: 10),
            SquadSessionTask(
              id: 't2',
              title: 'Giãn cơ',
              done: true,
              doneBy: [SquadSessionMember(userId: 'u', name: 'Minh')],
            ),
          ]),
        );

        expect(find.byType(TaskChecklist), findsOneWidget, reason: 'the same box a personal event\'s tasks are in');
        expect(find.text('Xoay khớp'), findsOneWidget);
        expect(find.text('10m'), findsOneWidget);
        expect(find.text('1/2'), findsOneWidget, reason: 'the caller has done one of the two');
        expect(find.text('0/3'), findsOneWidget, reason: 'nobody in the squad has warmed up');
        expect(find.text('1/3'), findsOneWidget);

        await tester.ensureVisible(find.byType(ShadCheckbox).first);
        await tester.tap(find.byType(ShadCheckbox).first);
        await tester.pumpAndSettle();

        expect(api.calls, ['task:run:t1:2026-09-28:true']);
        expect(find.text('2/2'), findsOneWidget, reason: 'the panel counts the tick at once');
        expect(find.text('0/3'), findsNothing);
        expect(find.text('1/3'), findsNWidgets(2));
        expect(api.calls.where((c) => c.startsWith('checkIn')), isEmpty, reason: 'a task does not mark the session done');
      });
    });

    testWidgets('a session the server no longer takes a check-in for says so, and sends nothing', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(day: DateTime(2026, 9, 20), checkInOpen: false));

        expect(find.text('Too late to mark done'), findsOneWidget);
        await tester.tap(find.text('Too late to mark done'));
        await tester.pumpAndSettle();
        expect(api.calls, isEmpty, reason: 'the server refuses it: past the week, or before the member joined');
      });
    });

    testWidgets('a session still to come has its tasks ticked all the same, but cannot be marked done',
        (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(
          tester,
          FakeSquadCalendarApi.session(
            day: DateTime(2026, 9, 29),
            tasks: const [SquadSessionTask(id: 't1', title: 'Chuẩn bị giày', done: false)],
          ),
        );

        await tester.ensureVisible(find.byType(ShadCheckbox));
        await tester.tap(find.byType(ShadCheckbox));
        await tester.pumpAndSettle();

        expect(api.calls, ['task:run:t1:2026-09-29:true'], reason: 'ticking tasks was locked until the day came');
        await tester.tap(find.text('This session is still to come'));
        await tester.pumpAndSettle();
        expect(api.calls.where((c) => c.startsWith('checkIn')), isEmpty);
      });
    });

    testWidgets('close leaves without changing anything', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session());

        await tester.ensureVisible(find.text('Close'));
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        expect(find.byType(DetailsSheet), findsNothing);
        expect(api.calls, isEmpty);
      });
    });

    testWidgets('marking it done checks in for that day and says what it earned', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session());

        expect(find.text('Nobody has done it yet'), findsOneWidget);
        await tester.tap(find.text('Mark my part done'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('checkIn:run:2026-09-28'));
        expect(find.text('Done! +10 XP'), findsOneWidget);
        expect(find.text('Mark my part done'), findsNothing, reason: 'the sheet closes');
      });
    });

    testWidgets('a session still to come cannot be marked done yet', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(day: DateTime(2026, 9, 29)));

        await tester.tap(find.text('This session is still to come'));
        await tester.pumpAndSettle();

        expect(api.calls.where((c) => c.startsWith('checkIn')), isEmpty);
      });
    });

    testWidgets('once done, it can be taken back', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(checkedIn: true));

        await tester.tap(find.text('I have not done it'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('undo:run:2026-09-28'));
      });
    });

    testWidgets('a failure keeps the sheet open and says so', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session());
        api.failNext = Exception('offline');

        await tester.tap(find.text('Mark my part done'));
        await tester.pumpAndSettle();

        expect(find.text('That did not work. Try again.'), findsOneWidget);
        expect(find.text('Mark my part done'), findsOneWidget);
      });
    });

    testWidgets('a member who does not lead the squad sees no edit or delete', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(canManage: false));

        expect(find.text('Edit'), findsNothing);
        expect(find.text('Delete'), findsNothing);
      });
    });

    testWidgets('deleting a day of a series asks which, and deletes only that day', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(canManage: true));

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('The whole series'), findsOneWidget);
        await tester.tap(find.text('Only this day'));
        await tester.pumpAndSettle();

        expect(api.calls, contains('delete:run:2026-09-28'));
      });
    });

    testWidgets('deleting a single session deletes the event', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openSession(tester, FakeSquadCalendarApi.session(canManage: true, recurrenceRule: null));

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();
        expect(find.text('Only this day'), findsNothing);
        await tester.tap(find.widgetWithText(ShadButton, 'Delete').last);
        await tester.pumpAndSettle();

        expect(api.calls, contains('delete:run'));
      });
    });
  });

  /// The form's own button, scrolled into view first: the sheet is taller than the test screen.
  Future<void> press(WidgetTester tester, String label) async {
    final button = find.widgetWithText(ShadButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  /// Opens the repeat menu, showing [current], and picks [choice].
  Future<void> repeat(WidgetTester tester, String current, String choice) async {
    await tester.ensureVisible(find.text(current));
    await tester.tap(find.text(current));
    await tester.pumpAndSettle();
    await tester.tap(find.text(choice).last);
    await tester.pumpAndSettle();
  }

  Future<void> openNew(WidgetTester tester) =>
      pump(tester, open: (context) => showSquadEventSheet(context, squadId: 'squad-1', squadName: 'Chạy sáng'));

  SquadSession overnight({String? categoryId, String? recurrenceRule}) => SquadSession(
        eventId: 'night',
        squadId: 'squad-1',
        squadName: 'Chạy sáng',
        title: 'Trực đêm',
        startTime: DateTime(2026, 9, 29, 19).toUtc(),
        endTime: DateTime(2026, 9, 30, 1).toUtc(),
        occurrenceDate: DateTime(2026, 9, 29),
        recurrenceRule: recurrenceRule,
        categoryId: categoryId,
        createdByUserId: 'member',
        canManage: true,
        checkedIn: false,
        memberCount: 3,
      );

  Future<void> openEditing(WidgetTester tester, SquadSession session) => pump(tester,
      open: (context) => showSquadEventSheet(context, squadId: 'squad-1', squadName: 'Chạy sáng', editing: session));

  group('the event form', () {
    testWidgets('reads like the personal form: the same sections, button and repeat menu', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        for (final section in ['Title', 'Date', 'Time', 'Repeat']) {
          expect(find.text(section), findsOneWidget, reason: section);
        }
        expect(find.text('Does not repeat'), findsOneWidget);
        expect(find.widgetWithText(ShadButton, 'Create Event'), findsOneWidget);
      });
    });

    testWidgets('refuses an event without a title', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        await press(tester, 'Create Event');

        expect(find.text('Please enter an event title'), findsOneWidget);
        expect(api.calls, isEmpty);
      });
    });

    testWidgets('adds an event repeating every week on its own weekday', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        await tester.enterText(find.byType(EditableText), 'Chạy bộ nhóm');
        // 15:00 today by default, a Monday.
        await repeat(tester, 'Does not repeat', 'Every week on Monday');
        await press(tester, 'Create Event');

        expect(api.calls, ['create:squad-1']);
        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=WEEKLY;BYDAY=MO');
        expect(api.drafts.single.title, 'Chạy bộ nhóm');
      });
    });

    testWidgets('repeats Monday to Friday from the menu, as the personal form does', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        await tester.enterText(find.byType(EditableText), 'Chạy bộ nhóm');
        await repeat(tester, 'Does not repeat', 'Every weekday (Mon-Fri)');
        await press(tester, 'Create Event');

        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR');
      });
    });

    testWidgets('a custom repeat picks its own days', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        await tester.enterText(find.byType(EditableText), 'Chạy bộ nhóm');
        await repeat(tester, 'Does not repeat', 'Custom...');
        await tester.ensureVisible(find.text('Wed'));
        await tester.tap(find.text('Wed'));
        await tester.pumpAndSettle();
        await press(tester, 'Create Event');

        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=WEEKLY;BYDAY=MO,WE', reason: 'Monday, the start, and Wednesday');
      });
    });

    testWidgets('editing starts from the event and replaces the whole series', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final session = FakeSquadCalendarApi.session(canManage: true);
        await openEditing(tester, session);

        expect(find.text('Changes apply to every session of it'), findsOneWidget);
        expect(find.text('Every day'), findsOneWidget, reason: 'the menu opens on the event\'s own repeat');
        await press(tester, 'Update');

        expect(api.calls, ['update:run']);
        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=DAILY');
        expect(api.drafts.single.startTime, session.startTime.toLocal());
      });
    });

    testWidgets('an event on chosen days opens as a custom repeat and keeps them', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openEditing(tester, overnight(recurrenceRule: 'RRULE:FREQ=WEEKLY;BYDAY=TU,TH'));

        expect(find.text('Custom...'), findsOneWidget);
        await press(tester, 'Update');

        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=WEEKLY;BYDAY=TU,TH');
      });
    });

    testWidgets('keeps a session that runs past midnight, ending the next day', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openEditing(tester, overnight());

        expect(find.text('+1 day'), findsOneWidget);
        await press(tester, 'Update');

        expect(api.calls, ['update:night'], reason: 'it used to be refused: "the end must be after the start"');
        expect(api.drafts.single.endTime, DateTime(2026, 9, 30, 1));
      });
    });

    testWidgets('offers the squad\'s own categories, and keeps the one the event has', (tester) async {
      api.categories = {
        'squad-1': [const EventCategory(id: 'cat-1', name: 'Thể thao', colorPreset: 'Green')],
      };
      await withClock(Clock.fixed(_now), () async {
        await openEditing(tester, overnight(categoryId: 'cat-1'));

        expect(find.text('Thể thao'), findsOneWidget);
        await press(tester, 'Update');

        expect(api.drafts.single.categoryId, 'cat-1');
      });
    });

    testWidgets('adds tasks with every field the personal form asks for', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        await tester.tap(find.text('Add Task'));
        await tester.pumpAndSettle();
        final fields = find.descendant(of: find.byType(ShadDialog), matching: find.byType(EditableText));
        expect(fields, findsNWidgets(3), reason: 'title, description and estimate, as the personal dialog has');
        await tester.enterText(fields.at(0), 'Khởi động');
        await tester.enterText(fields.at(1), 'Xoay khớp');
        await tester.enterText(fields.at(2), '10');
        await tester.tap(find.text('MEDIUM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('High').last);
        await tester.pumpAndSettle();
        await tester.tap(find.descendant(of: find.byType(ShadDialog), matching: find.text('Save')));
        await tester.pumpAndSettle();

        expect(find.text('Khởi động'), findsOneWidget);
        expect(find.text('10 min'), findsOneWidget);
        expect(find.text('High'), findsOneWidget, reason: 'its difficulty badge');

        await tester.enterText(find.byType(EditableText).first, 'Chạy bộ nhóm');
        await press(tester, 'Create Event');

        final task = api.drafts.single.tasks.single;
        expect((task.id, task.title, task.description, task.priority, task.estimatedMinutes),
            (null, 'Khởi động', 'Xoay khớp', TaskPriority.high, 10));
      });
    });

    testWidgets('editing keeps the tasks it has, by id, and drops one removed', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openEditing(
          tester,
          FakeSquadCalendarApi.session(canManage: true, tasks: const [
            SquadSessionTask(
              id: 't1',
              title: 'Khởi động',
              done: false,
              description: 'Xoay khớp',
              priority: TaskPriority.low,
              estimatedMinutes: 10,
            ),
            SquadSessionTask(id: 't2', title: 'Giãn cơ', done: false),
          ]),
        );

        await tester.ensureVisible(find.byIcon(LucideIcons.trash).last);
        await tester.tap(find.byIcon(LucideIcons.trash).last);
        await tester.pumpAndSettle();
        await press(tester, 'Update');

        final kept = api.drafts.single.tasks.single;
        expect((kept.id, kept.title), ('t1', 'Khởi động'), reason: 'the id is what keeps who ticked it');
        expect((kept.description, kept.priority, kept.estimatedMinutes), ('Xoay khớp', TaskPriority.low, 10),
            reason: 'a task the form did not touch goes back as it came');
      });
    });

    testWidgets('shows no category picker for a squad without categories', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await openNew(tester);

        expect(find.text('Category'), findsNothing);
      });
    });
  });

  group('the squad screen', () {
    testWidgets('lists the coming week of the squad\'s calendar', (tester) async {
      api.sessions = [FakeSquadCalendarApi.session(), FakeSquadCalendarApi.session(squadId: 'other')];

      await pump(tester,
          child: const SingleChildScrollView(
              child: SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng', canAdd: true)));

      expect(api.calls, ['fetch:squad-1']);
      expect(find.text('Chạy bộ nhóm'), findsOneWidget);
      expect(find.text('0/3 done'), findsOneWidget);
    });

    testWidgets('says so when nothing is planned', (tester) async {
      await pump(tester, child: const SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng', canAdd: true));

      expect(find.text('Nothing planned for the next 7 days'), findsOneWidget);
    });

    testWidgets('offers adding to the calendar to the leader only', (tester) async {
      await pump(tester, child: const SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng', canAdd: false));
      expect(find.text('Add'), findsNothing, reason: 'a member cannot add; the server would refuse it');

      await pump(tester, child: const SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng', canAdd: true));
      expect(find.text('Add'), findsOneWidget);
    });
  });
}
