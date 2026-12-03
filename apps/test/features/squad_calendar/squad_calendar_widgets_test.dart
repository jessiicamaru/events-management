import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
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

  setUp(() => api = FakeSquadCalendarApi());

  /// [child] in the app's shell, or a button that opens it with [open].
  Future<void> pump(WidgetTester tester, {Widget? child, void Function(BuildContext)? open}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...commonTestOverrides,
        ...signedInOverrides,
        apiServiceProvider.overrideWithValue(api),
        signalrConnectionProvider.overrideWith(NoSignalr.new),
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
    });
  });

  group('a session\'s details', () {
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

    testWidgets('only the creator and the leader see edit and delete', (tester) async {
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

  group('the event form', () {
    testWidgets('refuses an event without a title', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await pump(tester, open: (context) => showSquadEventSheet(context, squadId: 'squad-1', squadName: 'Chạy sáng'));

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(find.text('Give it a title'), findsOneWidget);
        expect(api.calls, isEmpty);
      });
    });

    testWidgets('adds a weekly event to the squad\'s calendar', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        await pump(tester, open: (context) => showSquadEventSheet(context, squadId: 'squad-1', squadName: 'Chạy sáng'));

        await tester.enterText(find.byType(EditableText), 'Chạy bộ nhóm');
        await tester.tap(find.text('Weekly'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(api.calls, ['create:squad-1']);
        // 15:00 today by default, a Monday: weekly repeats on it unless other days are picked.
        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=WEEKLY;BYDAY=MO');
        expect(api.drafts.single.title, 'Chạy bộ nhóm');
      });
    });

    testWidgets('editing starts from the event and replaces it', (tester) async {
      await withClock(Clock.fixed(_now), () async {
        final session = FakeSquadCalendarApi.session(canManage: true);
        await pump(tester,
            open: (context) => showSquadEventSheet(context, squadId: 'squad-1', squadName: 'Chạy sáng', editing: session));

        expect(find.text('Changes apply to every session of it'), findsOneWidget);
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(api.calls, ['update:run']);
        expect(api.drafts.single.recurrenceRule, 'RRULE:FREQ=DAILY');
        expect(api.drafts.single.startTime, session.startTime.toLocal());
      });
    });
  });

  group('the squad screen', () {
    testWidgets('lists the coming week of the squad\'s calendar', (tester) async {
      api.sessions = [FakeSquadCalendarApi.session(), FakeSquadCalendarApi.session(squadId: 'other')];

      await pump(tester, child: const SingleChildScrollView(child: SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng')));

      expect(api.calls, ['fetch:squad-1']);
      expect(find.text('Chạy bộ nhóm'), findsOneWidget);
      expect(find.text('0/3 done'), findsOneWidget);
    });

    testWidgets('says so when nothing is planned', (tester) async {
      await pump(tester, child: const SquadUpcomingSection(squadId: 'squad-1', squadName: 'Chạy sáng'));

      expect(find.text('Nothing planned for the next 7 days'), findsOneWidget);
    });
  });
}
