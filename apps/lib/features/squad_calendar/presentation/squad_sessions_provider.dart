import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/auth/presentation/providers/auth_provider.dart';
import 'package:habit_tracker/features/calendar/presentation/events_provider.dart';
import 'package:habit_tracker/features/habits/presentation/providers/heatmap_provider.dart';
import 'package:habit_tracker/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_provider.dart';

part 'squad_sessions_provider.g.dart';

/// Goes up whenever a squad calendar may have changed — the server says so over SignalR,
/// or this app just changed one — so everything that shows one reloads.
///
/// One listener for the whole app: `off` by method name alone would remove every other
/// provider's handler for it too, so each handler is removed by reference.
@riverpod
class SquadCalendarVersion extends _$SquadCalendarVersion {
  @override
  int build() {
    final connection = ref.watch(signalrConnectionProvider).value;
    if (connection != null) {
      void onUpdated(List<Object?>? _) => state++;
      connection.on(AppConstants.squadCalendarUpdatedEvent, onUpdated);
      ref.onDispose(() => connection.off(AppConstants.squadCalendarUpdatedEvent, method: onUpdated));
    }
    return 0;
  }

  void changed() => state++;
}

/// The range to ask the server for: what the calendar shows, or the window around [now]
/// before it has said — never wider than the server answers.
CalendarViewRange squadSessionsRange(CalendarViewRange? browsed, DateTime now) {
  final start = browsed?.startTime ?? now.subtract(AppConstants.upcomingWindowBehind);
  final end = browsed?.endTime ?? now.add(AppConstants.upcomingWindowAhead);
  final widest = start.add(const Duration(days: AppConstants.squadSessionsMaxRangeDays));
  return CalendarViewRange(start, end.isAfter(widest) ? widest : end);
}

/// The sessions of every squad the user belongs to, over the range the calendar shows.
///
/// Kept apart from `eventsProvider` on purpose: that one also feeds reminders, the home
/// screen widgets and personal stats, none of which are about a squad's calendar.
@riverpod
class SquadSessionsNotifier extends _$SquadSessionsNotifier {
  @override
  Future<List<SquadSession>> build() async {
    // Every watch before the first await; see EventsNotifier.build.
    final range = ref.watch(calendarViewRangeProvider);
    ref.watch(squadCalendarVersionProvider);
    final tokenFuture = ref.watch(authProvider.future);

    if (await tokenFuture == null) return const [];

    final fetch = squadSessionsRange(range, DateTime.now());
    return ref.read(apiServiceProvider).fetchSquadSessions(from: fetch.startTime, to: fetch.endTime);
  }
}

/// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.
@riverpod
Future<List<SquadSession>> squadUpcoming(Ref ref, String squadId) async {
  ref.watch(squadCalendarVersionProvider);
  final tokenFuture = ref.watch(authProvider.future);
  if (await tokenFuture == null) return const [];

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return ref.read(apiServiceProvider).fetchSquadSessions(
        from: today,
        to: today.add(const Duration(days: AppConstants.squadUpcomingDays)),
        squadId: squadId,
      );
}

/// What a member does to a squad's calendar. Each change reloads every view of it, and a
/// check-in or its undo also the XP it moved: the user's profile and the squads' totals.
class SquadCalendarActions {
  SquadCalendarActions(this._ref);

  final Ref _ref;

  ApiService get _api => _ref.read(apiServiceProvider);

  Future<void> create(String squadId, SquadEventDraft draft) async {
    await _api.createSquadEvent(squadId, draft);
    _changed();
  }

  Future<void> update(String eventId, SquadEventDraft draft) async {
    await _api.updateSquadEvent(eventId, draft);
    _changed();
  }

  /// The whole event, or with [onlyThisDay] only that session of a series.
  Future<void> delete(SquadSession session, {required bool onlyThisDay}) async {
    await _api.deleteSquadEvent(session.eventId, occurrenceDate: onlyThisDay ? session.occurrenceDateText() : null);
    _changed();
  }

  /// Returns the XP the check-in granted.
  Future<int> checkIn(SquadSession session) async {
    final xp = await _api.checkInSquadSession(session.eventId, session.occurrenceDateText());
    _changed(xpMoved: true);
    return xp;
  }

  Future<void> undoCheckIn(SquadSession session) async {
    await _api.undoSquadCheckIn(session.eventId, session.occurrenceDateText());
    _changed(xpMoved: true);
  }

  /// Ticks [task] for the caller at [session], or takes it back. No XP moves: a task is not
  /// the session.
  Future<void> setTaskDone(SquadSession session, SquadSessionTask task, {required bool done}) async {
    await _api.setSquadTaskDone(session.eventId, task.id, session.occurrenceDateText(), done: done);
    _changed();
  }

  void _changed({bool xpMoved = false}) {
    _ref.read(squadCalendarVersionProvider.notifier).changed();
    if (!xpMoved) return;
    _ref.invalidate(userProfileProvider);
    _ref.invalidate(activeSquadProvider);
    _ref.invalidate(squadsListProvider);
    _ref.invalidate(heatmapProvider);
  }
}

/// Kept alive: a widget reads it once and calls it later, after an await — an auto-disposed
/// one would be gone by then, and so would the [Ref] it acts through.
@Riverpod(keepAlive: true)
SquadCalendarActions squadCalendarActions(Ref ref) => SquadCalendarActions(ref);
