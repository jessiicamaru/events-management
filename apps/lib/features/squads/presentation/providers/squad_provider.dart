import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/features/squads/domain/models/squad_model.dart';
import 'package:habit_tracker/features/squads/domain/models/pending_squad_request.dart';
import 'package:habit_tracker/features/auth/presentation/providers/auth_provider.dart';

// List of all squads the user belongs to
final squadsListProvider = AsyncNotifierProvider<SquadsListNotifier, List<MySquadSummaryModel>>(() => SquadsListNotifier());

class SquadsListNotifier extends AsyncNotifier<List<MySquadSummaryModel>> {
  @override
  Future<List<MySquadSummaryModel>> build() async {
    final authState = ref.watch(authProvider);
    final token = authState.value;
    if (token == null) {
      if (authState.isLoading) {
        return Completer<List<MySquadSummaryModel>>().future;
      }
      return [];
    }
    return _fetchList();
  }

  Future<List<MySquadSummaryModel>> _fetchList() async {
    final api = ref.read(apiServiceProvider);
    return await api.fetchMySquads();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetchList());
  }

  /// Fetches the list again without showing it loading, for a change the server announced. A
  /// failure keeps the list shown: nobody asked for this fetch, so nobody is told it failed.
  Future<void> reload() async {
    try {
      state = AsyncData(await _fetchList());
    } catch (_) {}
  }
}

/// The user's requests to join that are still waiting for a leader. The squad list shows only
/// approved memberships, so a request had nowhere to be seen or withdrawn.
final pendingSquadRequestsProvider =
    AsyncNotifierProvider<PendingSquadRequests, List<PendingSquadRequest>>(PendingSquadRequests.new);

class PendingSquadRequests extends AsyncNotifier<List<PendingSquadRequest>> {
  @override
  Future<List<PendingSquadRequest>> build() async {
    final authState = ref.watch(authProvider);
    if (authState.value == null) {
      return authState.isLoading ? Completer<List<PendingSquadRequest>>().future : const [];
    }
    return ref.read(apiServiceProvider).fetchMyPendingRequests();
  }

  /// Fetches again without showing it loading; a failure keeps what is shown.
  Future<void> reload() async {
    try {
      state = AsyncData(await ref.read(apiServiceProvider).fetchMyPendingRequests());
    } catch (_) {}
  }

  /// Withdraws the request to join [squadId]; throws when the server refuses.
  Future<void> withdraw(String squadId) async {
    await ref.read(apiServiceProvider).leaveSquad(squadId);
    state = AsyncData([for (final r in state.value ?? const <PendingSquadRequest>[]) if (r.squadId != squadId) r]);
  }
}

// Active/Selected Squad ID
class ActiveSquadIdNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(authProvider);
    return null;
  }

  @override
  set state(String? val) => super.state = val;
}

final activeSquadIdProvider = NotifierProvider<ActiveSquadIdNotifier, String?>(() => ActiveSquadIdNotifier());

// Details of the currently selected active squad
final activeSquadProvider = AsyncNotifierProvider<ActiveSquadNotifier, SquadModel?>(() => ActiveSquadNotifier());

class ActiveSquadNotifier extends AsyncNotifier<SquadModel?> {
  @override
  Future<SquadModel?> build() async {
    final authState = ref.watch(authProvider);
    final token = authState.value;
    if (token == null) {
      if (authState.isLoading) {
        return Completer<SquadModel?>().future;
      }
      return null;
    }

    final activeId = ref.watch(activeSquadIdProvider);
    if (activeId == null) {
      // Default to the first squad in the user's list if available
      final squadsList = ref.watch(squadsListProvider);
      return squadsList.when(
        data: (list) {
          if (list.isNotEmpty) {
            // Delay to avoid modifying state during build
            Future.microtask(() {
              ref.read(activeSquadIdProvider.notifier).state = list.first.id;
            });
          }
          return null;
        },
        loading: () => null,
        error: (err, stack) => null,
      );
    }
    return _fetchDetails(activeId);
  }

  /// Fetches [squadId] again, if it is the squad shown, without showing it loading — for a change
  /// the server announced. A squad the user is no longer in comes back as null. A failure keeps
  /// what is shown.
  Future<void> reload(String squadId) async {
    if (ref.read(activeSquadIdProvider) != squadId) return;
    try {
      state = AsyncData(await _fetchDetails(squadId));
    } catch (_) {}
  }

  Future<SquadModel?> _fetchDetails(String squadId) async {
    final api = ref.read(apiServiceProvider);
    return await api.fetchSquadDetails(squadId);
  }

  /// Runs [change] on [squadId], then shows the squad as it now is. A refusal is thrown to the
  /// caller, which says so, and the squad on screen stays as it was: it used to turn into an
  /// error, which callers that did not check for one showed as nothing at all.
  Future<void> _change(String squadId, Future<void> Function(ApiService api) change, {bool listToo = false}) async {
    await change(ref.read(apiServiceProvider));
    if (listToo) await ref.read(squadsListProvider.notifier).refresh();
    state = AsyncData(await _fetchDetails(squadId));
  }

  /// Creates a squad and makes it the one shown. Throws when the server refuses it.
  Future<void> createSquad(String name, int maxMembers, bool requireApproval) async {
    final created = await ref.read(apiServiceProvider).createSquad(name, maxMembers, requireApproval);
    await ref.read(squadsListProvider.notifier).refresh();
    ref.read(activeSquadIdProvider.notifier).state = created.id;
  }

  /// Asks to join [squadId]; true when that made the caller a member, false when the leader has
  /// to approve first. Throws when the server refuses it.
  Future<bool> joinSquad(String squadId) async {
    final approved = await ref.read(apiServiceProvider).joinSquad(squadId);
    await ref.read(squadsListProvider.notifier).refresh();
    if (!approved) await ref.read(pendingSquadRequestsProvider.notifier).reload();
    if (approved) ref.read(activeSquadIdProvider.notifier).state = squadId;
    return approved;
  }

  /// Leaves [squadId]; the caller's screens go back to the squad list. Throws when refused.
  Future<void> leaveSquad(String squadId) => _leave(squadId, (api) => api.leaveSquad(squadId));

  /// Deletes [squadId]; the caller's screens go back to the squad list. Throws when refused.
  Future<void> deleteSquad(String squadId) => _leave(squadId, (api) => api.deleteSquad(squadId));

  Future<void> _leave(String squadId, Future<void> Function(ApiService api) change) async {
    await change(ref.read(apiServiceProvider));
    await ref.read(squadsListProvider.notifier).refresh();
    if (ref.read(activeSquadIdProvider) == squadId) ref.read(activeSquadIdProvider.notifier).state = null;
  }

  Future<void> approveMember(String squadId, String targetUserId) =>
      _change(squadId, (api) => api.approveMember(squadId, targetUserId), listToo: true);

  /// Turns down a request to join, or removes a member.
  Future<void> rejectMember(String squadId, String targetUserId) =>
      _change(squadId, (api) => api.rejectMember(squadId, targetUserId), listToo: true);

  Future<void> updateSquadSettings(String squadId, String name, int maxMembers, bool requireApproval) =>
      _change(squadId, (api) => api.updateSquadSettings(squadId, name, maxMembers, requireApproval), listToo: true);

  Future<void> changeLeader(String squadId, String targetUserId) =>
      _change(squadId, (api) => api.changeLeader(squadId, targetUserId));

  Future<void> updateMemberSettings(String squadId,
          {String? nickname, required bool isMuted, required bool xpContributionEnabled}) =>
      _change(
          squadId,
          (api) => api.updateMemberSettings(squadId,
              nickname: nickname, isMuted: isMuted, xpContributionEnabled: xpContributionEnabled));

  Future<void> changeMemberNickname(String squadId, String targetUserId, String newNickname) =>
      _change(squadId, (api) => api.changeMemberNickname(squadId, targetUserId, newNickname));
}

// Redirect provider for backward compatibility
final squadProvider = Provider<AsyncValue<SquadModel?>>((ref) {
  return ref.watch(activeSquadProvider);
});
