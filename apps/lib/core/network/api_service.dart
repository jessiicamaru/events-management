import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/network/auth_interceptor.dart';
import 'package:habit_tracker/core/network/dio_client.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/assistant/domain/assistant_models.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_model.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_model.dart';
import 'package:habit_tracker/features/home/domain/models/activity_summary.dart';
import 'package:habit_tracker/features/home/domain/models/plan_vs_actual.dart';
import 'package:habit_tracker/features/habits/domain/models/habit_task_model.dart';
import 'package:habit_tracker/features/calendar/domain/models/event_task_model.dart';
import 'package:habit_tracker/features/calendar/models/event_category.dart';
import 'package:habit_tracker/features/squads/domain/models/squad_model.dart';
import 'package:habit_tracker/features/profile/domain/models/user_profile_model.dart';

import 'package:habit_tracker/features/auth/presentation/providers/auth_provider.dart';
import 'package:habit_tracker/features/squads/domain/models/pending_squad_request.dart';

final apiServiceProvider = Provider((ref) {
  final dio = DioClient().dio;
  
  dio.interceptors.add(AuthInterceptor(
    // Read the token from the provider's future — safe and correct.
    readToken: () => ref.read(authProvider.future),
    currentToken: () => ref.read(authProvider).value,
    onSessionExpired: () => ref.read(authProvider.notifier).logout(),
  ));
  
  return ApiService(dio);
});

class ApiService {
  final Dio _dio;
  Dio get dio => _dio;

  ApiService(this._dio);

  Future<Response> post(String path, {dynamic data}) async {
    return await _dio.post(path, data: data);
  }

  Future<void> syncHabit(HabitModel habit) async {
    try {
      await _dio.post('/habits', data: habit.toJson());
    } catch (e) {
      // Typically we'd save to local DB and sync later
      rethrow;
    }
  }

  Future<void> updateHabit(HabitModel habit) async {
    try {
      await _dio.put('/habits/${habit.id}', data: habit.toJson());
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteHabit(String id) async {
    try {
      await _dio.delete('/habits/$id');
    } catch (e) {
      rethrow;
    }
  }

  Future<List<HabitModel>> fetchHabits() async {
    final response = await _dio.get('/habits');
    final data = response.data as List;
    return data.map((json) => HabitModel.fromJson(json)).toList();
  }

  Future<void> syncEvent(EventModel event) async {
    try {
      await _dio.post('/events', data: event.toJson());
    } catch (e) {
      rethrow;
    }
  }

  /// Per-day activity for the last [days] days, aggregated on the server.
  Future<ActivitySummary> fetchActivitySummary({required int days}) async {
    final response = await _dio.get(
      '/analytics/summary',
      queryParameters: {'days': days},
    );
    return ActivitySummary.fromJson(response.data as Map<String, dynamic>);
  }

  /// Booked time against recorded time for the last [days] days, grouped by habit and
  /// by category. Aggregated by the server; see `GetPlanVsActualQuery`.
  Future<PlanVsActual> fetchPlanVsActual({required int days}) async {
    final response = await _dio.get(
      '/analytics/plan-vs-actual',
      queryParameters: {'days': days},
    );
    return PlanVsActual.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<EventModel>> fetchEvents({DateTime? startTime, DateTime? endTime}) async {
    final response = await _dio.get(
      '/events',
      queryParameters: {
        if (startTime != null) 'startTime': startTime.toUtc().toIso8601String(),
        if (endTime != null) 'endTime': endTime.toUtc().toIso8601String(),
      },
    );
    final data = response.data as List;
    return data.map((json) => EventModel.fromJson(json)).toList();
  }

  Future<void> toggleEvent(String id, bool isCompleted) async {
    await _dio.put(
      '/events/$id/toggle',
      data: {'isCompleted': isCompleted},
      options: Options(contentType: 'application/json'),
    );
  }

  Future<void> deleteEvent(String id, {String? deleteScope, DateTime? originalOccurrenceDate}) async {
    await _dio.delete(
      '/events/$id',
      queryParameters: {
        'deleteScope': ?deleteScope,
        'originalOccurrenceDate': ?originalOccurrenceDate?.toUtc().toIso8601String(),
      },
    );
  }

  Future<void> updateEvent(String id, Map<String, dynamic> data) async {
    await _dio.put(
      '/events/$id',
      data: data,
      options: Options(contentType: 'application/json'),
    );
  }

  /// [occurrenceStart] is required when [id] is a repeating series: it says which day
  /// the session was for, and the server completes that day only.
  Future<void> completeSession(
    String id,
    String actualDuration,
    bool updateCalendar, {
    DateTime? occurrenceStart,
  }) async {
    await _dio.put(
      '/events/$id/complete-session',
      data: {
        'actualDuration': actualDuration,
        'updateCalendar': updateCalendar,
        'occurrenceStart': ?occurrenceStart?.toUtc().toIso8601String(),
      },
      options: Options(contentType: 'application/json'),
    );
  }

  /// Gives one day of a repeating series its own event, with a fresh copy of the
  /// series' tasks, and returns that event's id. Asking again for the same day returns
  /// the same id.
  Future<String> materializeOccurrence(String seriesId, DateTime occurrenceStart) async {
    final response = await _dio.post(
      '/events/$seriesId/occurrences',
      data: {'occurrenceStart': occurrenceStart.toUtc().toIso8601String()},
      options: Options(contentType: 'application/json'),
    );
    return response.data as String;
  }
  // ── Squad calendars ─────────────────────────────────────────────────────────────

  /// Every session in [from, to) on the calendars of the caller's squads, or one squad's.
  /// The server takes at most `AppConstants.squadSessionsMaxRangeDays` at once.
  Future<List<SquadSession>> fetchSquadSessions({required DateTime from, required DateTime to, String? squadId}) async {
    final response = await _dio.get(
      '/squad-events',
      queryParameters: {
        'from': from.toUtc().toIso8601String(),
        'to': to.toUtc().toIso8601String(),
        'squadId': ?squadId,
      },
    );
    return [for (final json in (response.data as List).cast<Map<String, dynamic>>()) SquadSession.fromJson(json)];
  }

  Future<void> createSquadEvent(String squadId, SquadEventDraft draft) =>
      _dio.post('/squad-events', data: draft.toJson(squadId: squadId));

  /// Replaces the event's fields — for a series, every session of it.
  Future<void> updateSquadEvent(String eventId, SquadEventDraft draft) =>
      _dio.put('/squad-events/$eventId', data: draft.toJson());

  /// Deletes the event, or with [occurrenceDate] ("yyyy-MM-dd") only that day of a series.
  Future<void> deleteSquadEvent(String eventId, {String? occurrenceDate}) =>
      _dio.delete('/squad-events/$eventId', queryParameters: {'occurrenceDate': ?occurrenceDate});

  /// Marks the caller's part of the session on [occurrenceDate] done; returns the XP it granted.
  Future<int> checkInSquadSession(String eventId, String occurrenceDate) async {
    final response = await _dio.post('/squad-events/$eventId/check-ins/$occurrenceDate');
    return (response.data as Map<String, dynamic>)['awardedXp'] as int? ?? 0;
  }

  Future<void> undoSquadCheckIn(String eventId, String occurrenceDate) =>
      _dio.delete('/squad-events/$eventId/check-ins/$occurrenceDate');

  /// Ticks one of a squad event's tasks for the caller at the session on [occurrenceDate], or
  /// takes the tick back.
  Future<void> setSquadTaskDone(String eventId, String taskId, String occurrenceDate, {required bool done}) {
    final path = '/squad-events/$eventId/tasks/$taskId/checks/$occurrenceDate';
    return done ? _dio.post(path) : _dio.delete(path);
  }

  Future<List<MySquadSummaryModel>> fetchMySquads() async {
    final response = await _dio.get('/squads/list');
    return (response.data as List)
        .map((json) => MySquadSummaryModel.fromJson(json))
        .toList();
  }

  /// The caller's requests to join that no leader has answered yet.
  Future<List<PendingSquadRequest>> fetchMyPendingRequests() async {
    final response = await _dio.get('/squads/pending');
    return [
      for (final json in (response.data as List).cast<Map<String, dynamic>>()) PendingSquadRequest.fromJson(json),
    ];
  }

  Future<SquadModel?> fetchSquadDetails(String squadId) async {
    try {
      final response = await _dio.get('/squads', queryParameters: {'squadId': squadId});
      return SquadModel.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<SquadModel> createSquad(String name, int maxMembers, bool requireApproval) async {
    final response = await _dio.post('/squads', data: {
      'name': name,
      'maxMembers': maxMembers,
      'requireApproval': requireApproval,
    });
    return SquadModel.fromJson(response.data);
  }

  Future<bool> joinSquad(String squadId) async {
    final response = await _dio.post('/squads/join', data: {
      'squadId': squadId,
    });
    return response.data['isApproved'] as bool;
  }

  Future<void> approveMember(String squadId, String targetUserId) async {
    await _dio.post('/squads/$squadId/approve/$targetUserId');
  }

  Future<void> rejectMember(String squadId, String targetUserId) async {
    await _dio.post('/squads/$squadId/reject/$targetUserId');
  }

  Future<void> leaveSquad(String squadId) async {
    await _dio.delete('/squads/$squadId/leave');
  }

  Future<void> deleteSquad(String squadId) async {
    await _dio.delete('/squads/$squadId');
  }

  Future<void> updateSquadSettings(String squadId, String name, int maxMembers, bool requireApproval) async {
    await _dio.put('/squads/$squadId/settings', data: {
      'name': name,
      'maxMembers': maxMembers,
      'requireApproval': requireApproval,
    });
  }

  Future<void> changeLeader(String squadId, String targetUserId) async {
    await _dio.post('/squads/$squadId/change-leader', data: {
      'targetUserId': targetUserId,
    });
  }

  Future<void> updateMemberSettings(String squadId, {String? nickname, required bool isMuted, required bool xpContributionEnabled}) async {
    await _dio.put('/squads/$squadId/member-settings', data: {
      'nickname': nickname,
      'isMuted': isMuted,
      'xpContributionEnabled': xpContributionEnabled,
    });
  }

  Future<void> changeMemberNickname(String squadId, String targetUserId, String newNickname) async {
    await _dio.put('/squads/$squadId/member-nickname', data: {
      'targetUserId': targetUserId,
      'newNickname': newNickname,
    });
  }

  Future<List<SquadChatMessageModel>> fetchChatHistory(String squadId) async {
    final response = await _dio.get('/squads/$squadId/chat-history');
    return (response.data as List)
        .map((json) => SquadChatMessageModel.fromJson(json))
        .toList();
  }

  Future<UserProfileModel> fetchMe() async {
    final response = await _dio.get('/users/me');
    return UserProfileModel.fromJson(response.data);
  }

  Future<void> updateCosmetics({List<String>? unlockedEmojis, String? avatarBorderColor}) async {
    final data = <String, dynamic>{};
    if (unlockedEmojis != null) data['unlockedEmojis'] = unlockedEmojis;
    if (avatarBorderColor != null) data['avatarBorderColor'] = avatarBorderColor;
    
    await _dio.put('/users/me/cosmetics', data: data);
  }

  Future<void> updateProfile({
    String? displayName,
    String? bio,
    DateTime? dateOfBirth,
    String? gender,
    String? phoneNumber,
    String? avatar,
  }) async {
    final data = <String, dynamic>{};
    if (displayName != null) data['displayName'] = displayName;
    if (bio != null) data['bio'] = bio;
    if (dateOfBirth != null) data['dateOfBirth'] = dateOfBirth.toUtc().toIso8601String();
    if (gender != null) data['gender'] = gender;
    if (phoneNumber != null) data['phoneNumber'] = phoneNumber;
    if (avatar != null) data['avatar'] = avatar;
    
    await _dio.put('/users/me', data: data);
  }

  Future<void> changePassword(String currentPassword, String newPassword) async {
    await _dio.post('/users/me/change-password', data: {
      'currentPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  // --- Habit Tasks ---

  Future<List<HabitTaskModel>> fetchHabitTasks(String habitId) async {
    final response = await _dio.get('/habits/$habitId/tasks');
    final data = response.data as List;
    return data.map((json) => HabitTaskModel.fromJson(json)).toList();
  }

  Future<void> createHabitTask(String habitId, HabitTaskModel task) async {
    await _dio.post('/habits/$habitId/tasks', data: task.toJson());
  }

  Future<void> updateHabitTask(String habitId, HabitTaskModel task) async {
    await _dio.put('/habits/$habitId/tasks/${task.id}', data: task.toJson());
  }

  Future<void> deleteHabitTask(String habitId, String taskId) async {
    await _dio.delete('/habits/$habitId/tasks/$taskId');
  }

  Future<void> reorderHabitTasks(String habitId, List<Map<String, dynamic>> orders) async {
    await _dio.put('/habits/$habitId/tasks/reorder', data: orders);
  }

  // --- Event Tasks ---

  Future<List<EventTaskModel>> fetchEventTasks(String eventId) async {
    final response = await _dio.get('/events/$eventId/tasks');
    final data = response.data as List;
    return data.map((json) => EventTaskModel.fromJson(json)).toList();
  }

  Future<void> createEventTask(String eventId, EventTaskModel task) async {
    await _dio.post('/events/$eventId/tasks', data: task.toJson());
  }

  Future<void> updateEventTask(String eventId, EventTaskModel task) async {
    await _dio.put('/events/$eventId/tasks/${task.id}', data: task.toJson());
  }

  Future<void> deleteEventTask(String eventId, String taskId) async {
    await _dio.delete('/events/$eventId/tasks/$taskId');
  }

  Future<void> toggleEventTask(String eventId, String taskId, bool isCompleted) async {
    await _dio.patch('/events/$eventId/tasks/$taskId/toggle', data: {'isCompleted': isCompleted});
  }

  // --- Event Categories ---

  Future<List<EventCategory>> fetchEventCategories({String? squadId}) async {
    final queryParameters = <String, dynamic>{};
    if (squadId != null) queryParameters['squadId'] = squadId;
    
    final response = await _dio.get('/event-categories', queryParameters: queryParameters);
    final data = response.data as List;
    return data.map((json) => EventCategory.fromJson(json)).toList();
  }

  Future<EventCategory> createEventCategory(EventCategory category) async {
    final response = await _dio.post('/event-categories', data: category.toJson());
    // The backend might only return the ID, but we want the full object if possible. 
    // Assuming we construct the object locally or fetch it.
    return category.copyWith(id: response.data.toString());
  }

  Future<void> updateEventCategory(EventCategory category) async {
    await _dio.put('/event-categories/${category.id}', data: category.toJson());
  }

  Future<void> deleteEventCategory(String id, {String? replacementCategoryId}) async {
    final queryParams = <String, dynamic>{};
    if (replacementCategoryId != null) {
      queryParams['replacementCategoryId'] = replacementCategoryId;
    }
    await _dio.delete('/event-categories/$id', queryParameters: queryParams);
  }

  // --- Google Calendar Sync ---

  Future<void> connectGoogleCalendar(String authCode, String email) async {
    await _dio.post('/google-calendar/connect', data: {
      'authCode': authCode,
      'googleEmail': email,
    });
  }

  Future<void> syncGoogleCalendar() async {
    await _dio.post(
      '/google-calendar/sync',
      options: Options(
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
  }

  Future<void> disconnectGoogleCalendar() async {
    await _dio.post('/google-calendar/disconnect');
  }

  // --- Assistant ---
  // Failures come back as [AssistantException], so the chat can word each one; see
  // [assistantFailureOf].

  Future<AssistantSettings> fetchAssistantSettings() => _assistant(() async {
        final response = await _dio.get('/assistant/settings');
        return AssistantSettings.fromJson(response.data as Map<String, dynamic>);
      });

  Future<AssistantSettings> updateAssistantSettings({required bool enabled, required bool alwaysConfirm}) =>
      _assistant(() async {
        final response = await _dio.put('/assistant/settings', data: {
          'assistantEnabled': enabled,
          'alwaysConfirm': alwaysConfirm,
        });
        return AssistantSettings.fromJson(response.data as Map<String, dynamic>);
      });

  /// The id of the user's most recently used conversation, or null if there is none.
  Future<String?> fetchLatestAssistantConversationId() => _assistant(() async {
        final response = await _dio.get('/assistant/conversations');
        final list = response.data as List;
        return list.isEmpty ? null : (list.first as Map<String, dynamic>)['id'] as String;
      });

  Future<String> createAssistantConversation() => _assistant(() async {
        final response = await _dio.post('/assistant/conversations');
        return response.data as String;
      });

  Future<List<AssistantMessage>> fetchAssistantMessages(String conversationId) => _assistant(() async {
        final response = await _dio.get('/assistant/conversations/$conversationId/messages');
        return (response.data as List)
            .map((json) => AssistantMessage.fromJson(json as Map<String, dynamic>))
            .toList();
      });

  /// Runs one turn on the server and returns its reply. Slow by nature — the model and its
  /// tools run inside this request — hence its own timeout.
  Future<AssistantReply> sendAssistantMessage(String conversationId, String text) => _assistant(() async {
        final response = await _dio.post(
          '/assistant/conversations/$conversationId/messages',
          data: {'text': text},
          options: Options(receiveTimeout: const Duration(seconds: AppConstants.assistantReceiveTimeoutSeconds)),
        );
        return AssistantReply.fromJson(response.data as Map<String, dynamic>);
      });

  /// The user tapped "Add to calendar": the server creates the proposed habit and event.
  Future<AssistantProposal> applyAssistantProposal(String proposalId) => _proposalAction(proposalId, 'apply');

  Future<AssistantProposal> dismissAssistantProposal(String proposalId) => _proposalAction(proposalId, 'dismiss');

  /// Takes back an added proposal. Refused once a day of it holds the user's own work.
  Future<AssistantProposal> undoAssistantProposal(String proposalId) => _proposalAction(proposalId, 'undo');

  /// The title of the 409 problem that says a session to move or delete changed since
  /// (`ProposalActionOutcome.Stale` on the server); any other 409 problem is HasActivity.
  static const String _staleProposal = 'Stale';

  /// A 409 carrying the proposal means the card was out of date — already added, dismissed or
  /// undone, perhaps from another device. That is not an error: the card redraws from it.
  Future<AssistantProposal> _proposalAction(String proposalId, String action) async {
    try {
      final response = await _dio.post('/assistant/proposals/$proposalId/$action');
      return AssistantProposal.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.response?.statusCode == 409 && body is Map<String, dynamic> && body['id'] != null) {
        return AssistantProposal.fromJson(body);
      }
      if (e.response?.statusCode == 409) {
        final stale = body is Map<String, dynamic> && body['title'] == _staleProposal;
        throw AssistantException(stale ? AssistantFailure.proposalStale : AssistantFailure.proposalHasActivity);
      }
      if (e.response?.statusCode == 422) throw const AssistantException(AssistantFailure.proposalRefused);
      throw AssistantException(assistantFailureOf(e));
    }
  }

  Future<T> _assistant<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      throw AssistantException(assistantFailureOf(e));
    }
  }
}

/// What a failed assistant request means. The server answers a refusal with a problem
/// response whose status says why (`AssistantTurnStatus` on the server).
AssistantFailure assistantFailureOf(DioException e) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.connectionError:
      return AssistantFailure.network;
    default:
      break;
  }

  return switch (e.response?.statusCode) {
    503 => AssistantFailure.notConfigured,
    403 => AssistantFailure.disabled,
    429 => AssistantFailure.dailyLimit,
    502 => AssistantFailure.modelUnavailable,
    404 => AssistantFailure.conversationNotFound,
    _ => AssistantFailure.unknown,
  };
}
