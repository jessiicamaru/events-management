/// A member of a squad, as its calendar names them.
class SquadSessionMember {
  const SquadSessionMember({required this.userId, required this.name});

  final String userId;
  final String name;

  factory SquadSessionMember.fromJson(Map<String, dynamic> json) =>
      SquadSessionMember(userId: json['userId'] as String, name: json['name'] as String);
}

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
    );
  }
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
      };

  /// The weekdays a stored weekly rule names.
  static Set<int> weekdaysOf(String? rule) {
    final match = RegExp(r'BYDAY=([A-Z,]+)').firstMatch(rule ?? '');
    if (match == null) return {};
    return match.group(1)!.split(',').map((d) => _byDay.indexOf(d) + 1).where((d) => d > 0).toSet();
  }
}
