import 'package:signalr_netcore/hub_connection.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/features/calendar/models/event_category.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';

/// The squad calendar's endpoints, recorded. Everything else on [ApiService] is unused here.
class FakeSquadCalendarApi implements ApiService {
  FakeSquadCalendarApi({this.sessions = const []});

  List<SquadSession> sessions;

  /// Every squad calendar call, as "fetch", "create:squad", "update:event", "delete:event[:day]",
  /// "checkIn:event:day", "undo:event:day".
  final List<String> calls = [];
  final List<SquadEventDraft> drafts = [];

  /// Thrown by the next change instead of answering.
  Object? failNext;

  int awardedXp = 10;

  /// Each squad's own categories.
  Map<String, List<EventCategory>> categories = {};

  @override
  Future<List<EventCategory>> fetchEventCategories({String? squadId}) async => categories[squadId] ?? const [];

  void _maybeFail() {
    final failure = failNext;
    if (failure != null) {
      failNext = null;
      throw failure;
    }
  }

  @override
  Future<List<SquadSession>> fetchSquadSessions({required DateTime from, required DateTime to, String? squadId}) async {
    calls.add(squadId == null ? 'fetch' : 'fetch:$squadId');
    return squadId == null ? sessions : sessions.where((s) => s.squadId == squadId).toList();
  }

  @override
  Future<void> createSquadEvent(String squadId, SquadEventDraft draft) async {
    _maybeFail();
    calls.add('create:$squadId');
    drafts.add(draft);
  }

  @override
  Future<void> updateSquadEvent(String eventId, SquadEventDraft draft) async {
    _maybeFail();
    calls.add('update:$eventId');
    drafts.add(draft);
  }

  @override
  Future<void> deleteSquadEvent(String eventId, {String? occurrenceDate}) async {
    _maybeFail();
    calls.add(occurrenceDate == null ? 'delete:$eventId' : 'delete:$eventId:$occurrenceDate');
  }

  @override
  Future<int> checkInSquadSession(String eventId, String occurrenceDate) async {
    _maybeFail();
    calls.add('checkIn:$eventId:$occurrenceDate');
    return awardedXp;
  }

  @override
  Future<void> undoSquadCheckIn(String eventId, String occurrenceDate) async {
    _maybeFail();
    calls.add('undo:$eventId:$occurrenceDate');
  }

  @override
  Future<void> setSquadTaskDone(String eventId, String taskId, String occurrenceDate, {required bool done}) async {
    _maybeFail();
    calls.add('task:$eventId:$taskId:$occurrenceDate:$done');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');

  /// A daily 06:00–06:45 run of "Chạy sáng" on [day], local.
  static SquadSession session({
    String eventId = 'run',
    String squadId = 'squad-1',
    String squadName = 'Chạy sáng',
    DateTime? day,
    bool checkedIn = false,
    bool canManage = false,
    String? recurrenceRule = 'RRULE:FREQ=DAILY',
    List<SquadSessionMember> doneBy = const [],
    int memberCount = 3,
    List<SquadSessionTask> tasks = const [],
    bool checkInOpen = true,
  }) {
    final d = day ?? DateTime(2026, 9, 28);
    return SquadSession(
      eventId: eventId,
      squadId: squadId,
      squadName: squadName,
      title: 'Chạy bộ nhóm',
      startTime: DateTime(d.year, d.month, d.day, 6).toUtc(),
      endTime: DateTime(d.year, d.month, d.day, 6, 45).toUtc(),
      occurrenceDate: DateTime(d.year, d.month, d.day),
      recurrenceRule: recurrenceRule,
      createdByUserId: 'member',
      createdByName: 'Minh',
      canManage: canManage,
      checkedIn: checkedIn,
      doneBy: doneBy,
      memberCount: memberCount,
      tasks: tasks,
      checkInOpen: checkInOpen,
    );
  }
}

/// No realtime connection in tests.
class NoSignalr extends SignalrConnection {
  @override
  Future<HubConnection?> build() async => null;
}
