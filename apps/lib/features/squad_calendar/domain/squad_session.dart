import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';

/// A member of a squad, as its calendar names them.
class SquadSessionMember {
  const SquadSessionMember({required this.userId, required this.name});

  final String userId;
  final String name;

  factory SquadSessionMember.fromJson(Map<String, dynamic> json) =>
      SquadSessionMember(userId: json['userId'] as String, name: json['name'] as String);
}

/// One of a squad event's tasks at one session: done by the caller or not, and by whom.
class SquadSessionTask {
  const SquadSessionTask({
    required this.id,
    required this.title,
    required this.done,
    this.doneBy = const [],
    this.description,
    this.priority = TaskPriority.medium,
    this.estimatedMinutes,
  });

  final String id;
  final String title;
  final String? description;
  final TaskPriority priority;
  final int? estimatedMinutes;

  /// The caller has ticked it for this session.
  final bool done;

  /// Current members who have ticked it for this session.
  final List<SquadSessionMember> doneBy;

  factory SquadSessionTask.fromJson(Map<String, dynamic> json) => SquadSessionTask(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        priority: taskPriorityOf(json['priority'] as int?),
        estimatedMinutes: json['estimatedMinutes'] as int?,
        done: json['done'] as bool? ?? false,
        doneBy: [
          for (final m in (json['doneBy'] as List? ?? const []).cast<Map<String, dynamic>>()) SquadSessionMember.fromJson(m),
        ],
      );

  /// The same task with [done] and [doneBy] as given, for a tick shown before the reload.
  SquadSessionTask withDone(bool done, List<SquadSessionMember> doneBy) => SquadSessionTask(
        id: id,
        title: title,
        done: done,
        doneBy: doneBy,
        description: description,
        priority: priority,
        estimatedMinutes: estimatedMinutes,
      );
}

/// A task's difficulty as the server sends it — the number a personal task's has — with an
/// unknown one read as medium.
TaskPriority taskPriorityOf(int? value) => switch (value) {
      0 => TaskPriority.low,
      2 => TaskPriority.high,
      _ => TaskPriority.medium,
    };

/// The number the server stores [priority] as.
int taskPriorityValue(TaskPriority priority) => switch (priority) {
      TaskPriority.low => 0,
      TaskPriority.medium => 1,
      TaskPriority.high => 2,
    };

/// One session on a squad's calendar. The server expands a series into its sessions, so
/// every session is drawn as it is — no repeat rule to apply on this side.
///
/// Every member takes part in every session and marks their own part done ([checkedIn]).
/// A session is named by its local day ([occurrenceDate]): that is what a check-in is filed
/// under, and at most one session of an event falls on a day.
class SquadSession {
  const SquadSession({
    required this.eventId,
    required this.squadId,
    required this.squadName,
    required this.title,
    required this.startTime,
    required this.endTime,
    required this.occurrenceDate,
    required this.createdByUserId,
    required this.canManage,
    required this.checkedIn,
    required this.memberCount,
    this.recurrenceRule,
    this.categoryId,
    this.createdByName,
    this.doneBy = const [],
    this.reminderMinutesBefore = const [],
    this.tasks = const [],
    this.checkInOpen = true,
  });

  final String eventId;
  final String squadId;
  final String squadName;
  final String title;

  /// UTC, as the server sends it.
  final DateTime startTime;
  final DateTime endTime;

  /// The session's local day; its time part is always midnight.
  final DateTime occurrenceDate;
  final String? recurrenceRule;
  final String? categoryId;
  final String createdByUserId;
  final String? createdByName;

  /// The caller made the event or leads the squad, so may edit or delete it.
  final bool canManage;

  /// The caller has done this session.
  final bool checkedIn;

  /// Current members who have done it, out of [memberCount].
  final List<SquadSessionMember> doneBy;
  final int memberCount;
  final List<int> reminderMinutesBefore;

  /// The event's tasks, each member ticking their own at every session.
  final List<SquadSessionTask> tasks;

  /// The server still takes the caller's check-in: the day has come, it was not before they
  /// joined, and it is not more than a week ago. Checking in grants XP, so it is bounded.
  final bool checkInOpen;

  bool get repeats => recurrenceRule != null;

  /// One id per session, not per event: every day of a series shares the event's id.
  String get key => '$eventId@${occurrenceDateText()}';

  /// "yyyy-MM-dd", as the server files check-ins.
  String occurrenceDateText() =>
      '${occurrenceDate.year.toString().padLeft(4, '0')}-'
      '${occurrenceDate.month.toString().padLeft(2, '0')}-'
      '${occurrenceDate.day.toString().padLeft(2, '0')}';

  /// Whether the session's day has come, so it can be checked in.
  bool hasStarted(DateTime now) => !occurrenceDate.isAfter(DateTime(now.year, now.month, now.day));

  SquadSession copyWith({bool? checkedIn, List<SquadSessionMember>? doneBy}) => SquadSession(
        eventId: eventId,
        squadId: squadId,
        squadName: squadName,
        title: title,
        startTime: startTime,
        endTime: endTime,
        occurrenceDate: occurrenceDate,
        recurrenceRule: recurrenceRule,
        categoryId: categoryId,
        createdByUserId: createdByUserId,
        createdByName: createdByName,
        canManage: canManage,
        checkedIn: checkedIn ?? this.checkedIn,
        doneBy: doneBy ?? this.doneBy,
        memberCount: memberCount,
        reminderMinutesBefore: reminderMinutesBefore,
        tasks: tasks,
        checkInOpen: checkInOpen,
      );

  factory SquadSession.fromJson(Map<String, dynamic> json) {
    final date = DateTime.parse(json['occurrenceDate'] as String);
    return SquadSession(
      eventId: json['eventId'] as String,
      squadId: json['squadId'] as String,
      squadName: json['squadName'] as String,
      title: json['title'] as String,
      startTime: DateTime.parse(json['start'] as String).toUtc(),
      endTime: DateTime.parse(json['end'] as String).toUtc(),
      occurrenceDate: DateTime(date.year, date.month, date.day),
      recurrenceRule: json['recurrenceRule'] as String?,
      categoryId: json['categoryId'] as String?,
      createdByUserId: json['createdByUserId'] as String,
      createdByName: json['createdByName'] as String?,
      canManage: json['canManage'] as bool? ?? false,
      checkedIn: json['checkedIn'] as bool? ?? false,
      doneBy: [
        for (final m in (json['doneBy'] as List? ?? const []).cast<Map<String, dynamic>>()) SquadSessionMember.fromJson(m),
      ],
      memberCount: json['memberCount'] as int? ?? 0,
      reminderMinutesBefore: (json['reminderMinutesBefore'] as List? ?? const []).cast<int>(),
      tasks: [
        for (final t in (json['tasks'] as List? ?? const []).cast<Map<String, dynamic>>()) SquadSessionTask.fromJson(t),
      ],
      checkInOpen: json['checkInOpen'] as bool? ?? true,
    );
  }
}

/// A task as the event form lists it: an existing one by its [id], which keeps who ticked it,
/// or a new one.
class SquadTaskDraft {
  const SquadTaskDraft({
    this.id,
    required this.title,
    this.description,
    this.priority = TaskPriority.medium,
    this.estimatedMinutes,
  });

  /// A task the event already has, to edit in the form.
  SquadTaskDraft.of(SquadSessionTask task)
      : this(
          id: task.id,
          title: task.title,
          description: task.description,
          priority: task.priority,
          estimatedMinutes: task.estimatedMinutes,
        );

  final String? id;
  final String title;
  final String? description;
  final TaskPriority priority;
  final int? estimatedMinutes;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title.trim(),
        'description': description,
        'priority': taskPriorityValue(priority),
        'estimatedMinutes': estimatedMinutes,
      };
}

/// How a squad event repeats: the only two shapes the server accepts, plus none.
enum SquadEventRepeat {
  none,
  daily,
  weekly;

  static SquadEventRepeat of(String? rule) {
    if (rule == null) return SquadEventRepeat.none;
    return rule.contains('FREQ=DAILY') ? SquadEventRepeat.daily : SquadEventRepeat.weekly;
  }
}

/// The fields a squad event is created or replaced with.
class SquadEventDraft {
  const SquadEventDraft({
    required this.title,
    required this.startTime,
    required this.endTime,
    this.repeat = SquadEventRepeat.none,
    this.weekdays = const {},
    this.categoryId,
    this.reminderMinutesBefore = const [],
    this.tasks = const [],
  });

  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final SquadEventRepeat repeat;

  /// 1 = Monday … 7 = Sunday, for [SquadEventRepeat.weekly].
  final Set<int> weekdays;

  /// One of the squad's own categories, or none.
  final String? categoryId;
  final List<int> reminderMinutesBefore;

  /// The whole list, in order: saving replaces the event's tasks with it.
  final List<SquadTaskDraft> tasks;

  /// Monday to Friday, for the weekly repeat's quick pick.
  static const Set<int> workingDays = {1, 2, 3, 4, 5};

  static const List<String> _byDay = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

  /// The rule the server takes. Weekly with no day chosen falls back to the start's weekday.
  String? get recurrenceRule => switch (repeat) {
        SquadEventRepeat.none => null,
        SquadEventRepeat.daily => 'RRULE:FREQ=DAILY',
        SquadEventRepeat.weekly => 'RRULE:FREQ=WEEKLY;BYDAY='
            '${((weekdays.isEmpty ? {startTime.weekday} : weekdays).toList()..sort()).map((d) => _byDay[d - 1]).join(',')}',
      };

  Map<String, dynamic> toJson({String? squadId}) => {
        'squadId': ?squadId,
        'title': title.trim(),
        'startTime': startTime.toUtc().toIso8601String(),
        'endTime': endTime.toUtc().toIso8601String(),
        'recurrenceRule': recurrenceRule,
        'categoryId': categoryId,
        'reminderMinutesBefore': reminderMinutesBefore,
        'tasks': [for (final task in tasks) task.toJson()],
      };

  /// The weekdays a stored weekly rule names.
  static Set<int> weekdaysOf(String? rule) {
    final match = RegExp(r'BYDAY=([A-Z,]+)').firstMatch(rule ?? '');
    if (match == null) return {};
    return match.group(1)!.split(',').map((d) => _byDay.indexOf(d) + 1).where((d) => d > 0).toSet();
  }
}
