import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/features/auth/presentation/providers/auth_provider.dart';
import 'package:habit_tracker/features/profile/domain/models/user_profile_model.dart';
import 'package:habit_tracker/features/squad_calendar/domain/squad_session.dart';
import 'package:habit_tracker/features/profile/presentation/providers/user_profile_provider.dart';
import 'package:habit_tracker/features/squads/domain/models/pending_squad_request.dart';
import 'package:habit_tracker/features/squads/domain/models/squad_model.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_live_updates_provider.dart';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_chat_provider.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_pokes_provider.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_provider.dart';
import 'package:habit_tracker/features/squads/presentation/screens/squad_chat_screen.dart';
import 'package:habit_tracker/features/squads/presentation/screens/squad_dashboard_screen.dart';
import 'package:habit_tracker/features/squads/presentation/screens/squad_settings_screen.dart';
import 'package:habit_tracker/features/squads/presentation/screens/squads_list_screen.dart';
import 'package:habit_tracker/features/squads/presentation/widgets/squad_poke_listener.dart';
import '../../test_utils.dart';
import '../squad_calendar/fake_squad_calendar_api.dart' show NoSignalr;

const _me = 'me';
const _squadId = 's1';

const _nicknames = {_me: 'Tôi', 'lan': 'Lan', 'new': 'Minh'};

SquadMemberModel _member(String id, {String role = 'Member', bool approved = true}) => SquadMemberModel(
      userId: id,
      role: role,
      email: '$id@x.io',
      nickname: _nicknames[id],
      totalXP: 0,
      isMuted: false,
      xpContributionEnabled: true,
      isApproved: approved,
    );

SquadModel _squad(List<SquadMemberModel> members) => SquadModel(
      id: _squadId,
      name: 'Chạy sáng',
      maxMembers: 5,
      requireApproval: true,
      totalSquadXP: 0,
      members: members,
    );

/// A refusal as the server sends one: 400 with its reason as the body.
DioException _refused(String reason) {
  final request = RequestOptions(path: '/squads');
  return DioException(
    requestOptions: request,
    response: Response(requestOptions: request, statusCode: 400, data: reason),
    type: DioExceptionType.badResponse,
  );
}

/// The squad endpoints, recording each change; [refuse] makes the next changes fail.
class _FakeSquadApi implements ApiService {
  _FakeSquadApi(this.squad);

  SquadModel squad;
  Object? refuse;
  final List<String> calls = [];

  /// The user's unanswered requests; a withdrawal removes one.
  List<PendingSquadRequest> pending = [];

  /// How often each read was made, to see what a pushed change fetches again.
  int detailFetches = 0;
  int listFetches = 0;
  int pendingFetches = 0;

  /// When set, reads fail: a background reload must keep what is shown.
  Object? failReads;

  Future<void> _change(String call) async {
    calls.add(call);
    if (refuse != null) throw refuse!;
  }

  /// Whether the user is still in [squad]; the server answers 404, read as null, once they are not.
  bool stillIn = true;

  @override
  Future<SquadModel?> fetchSquadDetails(String squadId) async {
    detailFetches++;
    if (failReads != null) throw failReads!;
    return stillIn ? squad : null;
  }

  @override
  Future<List<MySquadSummaryModel>> fetchMySquads() async {
    listFetches++;
    if (failReads != null) throw failReads!;
    return [
      if (stillIn)
        MySquadSummaryModel(id: squad.id, name: squad.name, memberCount: squad.members.length, maxMembers: 5, totalSquadXP: squad.totalSquadXP),
    ];
  }

  @override
  Future<List<PendingSquadRequest>> fetchMyPendingRequests() async {
    pendingFetches++;
    if (failReads != null) throw failReads!;
    return pending;
  }

  /// Whether a join makes the caller a member at once, or waits for approval.
  bool joinApproved = true;

  /// How long creating takes: longer than the dialog takes to close, as on a real network.
  static const createLatency = Duration(seconds: 1);

  @override
  Future<SquadModel> createSquad(String name, int maxMembers, bool requireApproval) async {
    await Future<void>.delayed(createLatency);
    await _change('create:$name');
    return squad;
  }

  @override
  Future<bool> joinSquad(String squadId) async {
    await _change('join:$squadId');
    return joinApproved;
  }

  @override
  Future<void> approveMember(String squadId, String targetUserId) => _change('approve:$targetUserId');

  @override
  Future<void> rejectMember(String squadId, String targetUserId) => _change('reject:$targetUserId');

  @override
  Future<void> changeLeader(String squadId, String targetUserId) => _change('leader:$targetUserId');

  @override
  Future<void> leaveSquad(String squadId) async {
    await _change('leave:$squadId');
    pending = [for (final r in pending) if (r.squadId != squadId) r];
  }

  @override
  Future<void> deleteSquad(String squadId) => _change('delete:$squadId');

  /// The dashboard's calendar section, empty.
  @override
  Future<List<SquadSession>> fetchSquadSessions({required DateTime from, required DateTime to, String? squadId}) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profile extends UserProfileNotifier {
  @override
  Future<UserProfileModel> build() async => const UserProfileModel(id: _me, email: 'me@x.io', totalXP: 0);
}

class _ActiveId extends ActiveSquadIdNotifier {
  @override
  String? build() => _squadId;
}

class _FakePokes extends SquadPokes {
  final List<String> sent = [];
  Object? fail;

  /// When set, a poke waits for it, as it waits for the server.
  Completer<void>? hold;

  @override
  SquadPoke? build() => null;

  @override
  Future<void> poke(String squadId, String targetUserId) async {
    await hold?.future;
    if (fail != null) throw fail!;
    sent.add('poke:$targetUserId');
  }

  void receive(SquadPoke poke) => state = poke;
}

/// The app-wide connection, as far as the squad screens use it: handlers to register, and a way
/// for a test to push what the server would.
class _FakeHub implements HubConnection {
  final Map<String, List<MethodInvocationFunc>> handlers = {};

  @override
  void on(String methodName, MethodInvocationFunc newMethod) => (handlers[methodName] ??= []).add(newMethod);

  @override
  void off(String methodName, {MethodInvocationFunc? method}) => handlers[methodName]?.remove(method);

  void push(String methodName, List<Object?> args) {
    for (final handler in [...?handlers[methodName]]) {
      handler(args);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HubProvider extends SignalrConnection {
  _HubProvider(this.hub);

  final _FakeHub hub;

  @override
  Future<HubConnection?> build() async => hub;
}

class _FakeChat extends ValueNotifier<SquadChatState> implements SquadChat {
  _FakeChat(super.value);

  Object? fail;
  final List<String> sent = [];

  @override
  Future<void> sendMessage(String text) async {
    if (fail != null) throw fail!;
    sent.add(text);
  }
}

void main() {
  late _FakeSquadApi api;
  late _FakePokes pokes;
  late _FakeChat chat;

  setUp(() {
    api = _FakeSquadApi(_squad([_member(_me, role: 'Leader'), _member('lan'), _member('new', approved: false)]));
    pokes = _FakePokes();
    chat = _FakeChat(const SquadChatState(isConnected: true));
  });

  /// [screen] pushed over a first route, so going back to it can be seen.
  Future<void> pump(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ...commonTestOverrides,
        ...signedInOverrides,
        apiServiceProvider.overrideWithValue(api),
        userProfileProvider.overrideWith(_Profile.new),
        activeSquadIdProvider.overrideWith(_ActiveId.new),
        signalrConnectionProvider.overrideWith(NoSignalr.new),
        squadPokesProvider.overrideWith(() => pokes),
        squadChatProvider(_squadId).overrideWith((ref) => chat),
      ],
      child: ShadApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ShadButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
                child: const Text('squad list'),
              ),
            ),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('squad list'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  group('squad settings', () {
    testWidgets('a refused approval says why, and the squad stays on screen', (tester) async {
      api.refuse = _refused('Squad is full. Cannot approve.');
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.text('Approve'));

      expect(api.calls, ['approve:new']);
      expect(find.text('Squad is full. Cannot approve.'), findsOneWidget,
          reason: 'it used to fail without a word, leaving the provider in an error state');
      expect(find.text('Members'), findsOneWidget, reason: 'still the settings, not an error or a spinner');
    });

    testWidgets('an approval that goes through says so', (tester) async {
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.text('Approve'));

      expect(find.text('Minh joined the squad.'), findsOneWidget);
    });

    testWidgets('removing a member asks first, and cancelling removes nobody', (tester) async {
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.byType(PopupMenuButton<String>));
      await tester.tap(find.text('Kick'));
      await tester.pumpAndSettle();
      expect(find.text('Remove Lan from the squad?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(api.calls, isEmpty, reason: 'one mis-tap used to remove them');

      await tapVisible(tester, find.byType(PopupMenuButton<String>));
      await tester.tap(find.text('Kick'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(api.calls, ['reject:lan']);
      expect(find.text('Lan was removed from the squad.'), findsOneWidget);
    });

    testWidgets('handing over the lead asks first', (tester) async {
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.byType(PopupMenuButton<String>));
      await tester.tap(find.text('Transfer Leadership'));
      await tester.pumpAndSettle();
      expect(find.text('Make Lan the leader?'), findsOneWidget);
      await tester.tap(find.text('Make leader'));
      await tester.pumpAndSettle();

      expect(api.calls, ['leader:lan']);
    });

    testWidgets('leaving goes back to the squad list and says so', (tester) async {
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.text('Leave Squad'));
      await tester.tap(find.widgetWithText(ShadButton, 'Leave'));
      await tester.pumpAndSettle();

      expect(api.calls, ['leave:$_squadId']);
      expect(find.text('squad list'), findsOneWidget, reason: 'the dashboard behind switched to another squad');
      expect(find.text('You left Chạy sáng.'), findsOneWidget);
    });

    testWidgets('a refused leave stays put and says why', (tester) async {
      api.refuse = _refused('You are not a member of this squad');
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.text('Leave Squad'));
      await tester.tap(find.widgetWithText(ShadButton, 'Leave'));
      await tester.pumpAndSettle();

      expect(find.text('Members'), findsOneWidget);
      expect(find.text('You are not a member of this squad'), findsOneWidget);
    });

    testWidgets('the last member is told that leaving deletes the squad', (tester) async {
      api.squad = _squad([_member(_me, role: 'Leader')]);
      await pump(tester, const SquadSettingsScreen(squadId: _squadId));

      await tapVisible(tester, find.text('Leave Squad'));

      expect(find.text('You are the last member, so leaving deletes the squad and its calendar.'), findsOneWidget);
    });
  });

  group('the squad list', () {
    testWidgets('creating a squad opens it', (tester) async {
      await pump(tester, const SquadsListScreen());

      await tester.tap(find.byTooltip('Create Squad'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'Chạy sáng');
      await tester.tap(find.widgetWithText(ShadButton, 'Create'));
      // The dialog finishes closing first, as it does on a real network; then the squad arrives.
      await tester.pump();
      await tester.pump(_FakeSquadApi.createLatency ~/ 2);
      expect(find.byType(ShadDialog), findsNothing);
      await tester.pump(_FakeSquadApi.createLatency);
      await tester.pumpAndSettle();

      expect(api.calls, ['create:Chạy sáng']);
      expect(find.text('Leaderboard'), findsOneWidget,
          reason: "the dialog's own context was used after it closed, so nothing opened");
    });

    testWidgets('a refused squad says why', (tester) async {
      api.refuse = _refused('A squad needs a name of at most 50 characters.');
      await pump(tester, const SquadsListScreen());

      await tester.tap(find.byTooltip('Create Squad'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'x');
      await tester.tap(find.widgetWithText(ShadButton, 'Create'));
      await tester.pump(_FakeSquadApi.createLatency);
      await tester.pumpAndSettle();

      expect(find.text('A squad needs a name of at most 50 characters.'), findsOneWidget);
    });

    testWidgets('a join waiting for approval says so, and lists the request', (tester) async {
      api.joinApproved = false;
      await pump(tester, const SquadsListScreen());

      api.pending = [PendingSquadRequest(squadId: 's2', squadName: 'Bơi', requestedAt: DateTime.utc(2026, 9, 30))];
      await tester.tap(find.byTooltip('Join Squad'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), ' s2 ');
      await tester.tap(find.widgetWithText(ShadButton, 'Join'));
      await tester.pumpAndSettle();

      expect(api.calls, ['join:s2']);
      expect(find.text('Your request is waiting for the leader to approve it.'), findsOneWidget);
      expect(find.text('Bơi'), findsOneWidget, reason: 'a request used to be nowhere to be seen');
    });

    testWidgets('a request still waiting is listed, and can be withdrawn', (tester) async {
      api.pending = [PendingSquadRequest(squadId: 's2', squadName: 'Bơi', requestedAt: DateTime.utc(2026, 9, 30))];
      await pump(tester, const SquadsListScreen());

      expect(find.text('Waiting to join'), findsOneWidget);
      expect(find.text('Bơi'), findsOneWidget);
      expect(find.text('Chạy sáng'), findsOneWidget, reason: 'the squads the user is in, below');

      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();

      expect(api.calls, ['leave:s2'], reason: 'withdrawing is leaving a squad one was never let into');
      expect(find.text('Bơi'), findsNothing);
      expect(find.text('Your request to join Bơi was withdrawn.'), findsOneWidget);
    });

    testWidgets('someone with only a request waiting sees it, not the empty page', (tester) async {
      api.stillIn = false;
      api.pending = [PendingSquadRequest(squadId: 's2', squadName: 'Bơi', requestedAt: DateTime.utc(2026, 9, 30))];
      await pump(tester, const SquadsListScreen());

      expect(find.text('Bơi'), findsOneWidget);
    });
  });

  group('pokes', () {
    testWidgets('no poke on one\'s own row, and a poke is reported once it is sent', (tester) async {
      await pump(tester, const SquadDashboardScreen());

      expect(find.byIcon(LucideIcons.hand), findsOneWidget, reason: 'only Lan\'s row');
      await tapVisible(tester, find.byIcon(LucideIcons.hand));

      expect(pokes.sent, ['poke:lan']);
      expect(find.text('Poked Lan ✋'), findsOneWidget);
    });

    testWidgets('a poke is reported only once the server has it', (tester) async {
      pokes.hold = Completer<void>();
      await pump(tester, const SquadDashboardScreen());

      await tapVisible(tester, find.byIcon(LucideIcons.hand));
      expect(find.text('Poked Lan ✋'), findsNothing, reason: 'it used to say so before, and whether or not it was sent');

      pokes.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Poked Lan ✋'), findsOneWidget);
    });

    testWidgets('a poke that is not sent says so instead of claiming it was', (tester) async {
      pokes.fail = StateError('Not connected');
      await pump(tester, const SquadDashboardScreen());

      await tapVisible(tester, find.byIcon(LucideIcons.hand));

      expect(find.text('Poked Lan ✋'), findsNothing, reason: 'the first poke used to be lost and reported sent');
      expect(find.text('That did not work. Try again.'), findsOneWidget);
    });

    testWidgets('a poke received shows wherever the user is', (tester) async {
      await pump(tester, const SquadPokeListener(child: Text('any tab')));

      pokes.receive(const SquadPoke(squadId: _squadId, fromName: 'Lan'));
      await tester.pumpAndSettle();
      expect(find.text('Lan poked you ✋'), findsOneWidget);

      pokes.receive(const SquadPoke(squadId: _squadId, fromName: 'Lan', emoji: '🔥'));
      await tester.pumpAndSettle();
      expect(find.text('Lan sent you 🔥'), findsOneWidget);
    });
  });

  group('chat', () {
    Future<void> send(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.tap(find.byIcon(LucideIcons.send));
      await tester.pumpAndSettle();
    }

    testWidgets('a message that is not sent stays in the box, and says so', (tester) async {
      chat.fail = StateError('Chat is not connected');
      await pump(tester, const SquadChatScreen(squadId: _squadId, squadName: 'Chạy sáng'));

      await send(tester, 'Mai chạy nhé');

      expect(find.text('Mai chạy nhé'), findsOneWidget, reason: 'it used to be cleared and lost');
      expect(find.text('That did not work. Try again.'), findsOneWidget);
    });

    testWidgets('a message that is sent clears the box', (tester) async {
      await pump(tester, const SquadChatScreen(squadId: _squadId, squadName: 'Chạy sáng'));

      await send(tester, 'Mai chạy nhé');

      expect(chat.sent, ['Mai chạy nhé']);
      expect(find.text('Mai chạy nhé'), findsNothing);
    });

    testWidgets('a dropped connection says it is reconnecting, not the raw error', (tester) async {
      chat.value = const SquadChatState(isConnected: false, error: 'WebSocket closed with status code: 1006');
      await pump(tester, const SquadChatScreen(squadId: _squadId, squadName: 'Chạy sáng'));

      expect(find.text('Chat disconnected, reconnecting…'), findsOneWidget);
      expect(find.textContaining('1006'), findsNothing);
    });
  });

  group('changes other members make', () {
    late _FakeHub hub;
    late ProviderContainer container;

    setUp(() async {
      hub = _FakeHub();
      container = ProviderContainer(overrides: [
        ...signedInOverrides,
        apiServiceProvider.overrideWithValue(api),
        activeSquadIdProvider.overrideWith(_ActiveId.new),
        signalrConnectionProvider.overrideWith(() => _HubProvider(hub)),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.future);
      await container.read(signalrConnectionProvider.future);
      container.listen(squadLiveUpdatesProvider, (_, _) {});
      await container.read(activeSquadProvider.future);
      await container.read(squadsListProvider.future);
      await container.read(pendingSquadRequestsProvider.future);
    });

    Future<void> settle() => Future<void>.delayed(Duration.zero);

    test('a squad change reloads the list, the requests and the squad shown', () async {
      final before = (api.detailFetches, api.listFetches, api.pendingFetches);
      api.squad = _squad([...api.squad.members, _member('an')]);

      hub.push(AppConstants.squadChangedEvent, [_squadId]);
      await settle();

      expect((api.detailFetches, api.listFetches, api.pendingFetches), (before.$1 + 1, before.$2 + 1, before.$3 + 1));
      expect(container.read(activeSquadProvider).value!.members.map((m) => m.userId), contains('an'),
          reason: 'the leader never saw a new member or request arrive');
    });

    test('a check-in elsewhere updates the squad\'s XP on screen', () async {
      api.squad = api.squad.copyWith(totalSquadXP: 10);

      hub.push(AppConstants.squadCalendarUpdatedEvent, [_squadId]);
      await settle();

      expect(container.read(activeSquadProvider).value!.totalSquadXP, 10);
    });

    test('a change to another squad leaves the squad shown alone', () async {
      final before = api.detailFetches;

      hub.push(AppConstants.squadChangedEvent, ['another']);
      await settle();

      expect(api.detailFetches, before);
    });

    test('a member who was removed sees the squad go', () async {
      api.stillIn = false;

      hub.push(AppConstants.squadCalendarUpdatedEvent, [_squadId]);
      await settle();

      expect(container.read(activeSquadProvider).value, isNull);
      expect(container.read(squadsListProvider).value, isEmpty);
    });

    test('a reload that fails keeps what is shown, without an error', () async {
      final shown = container.read(activeSquadProvider).value;
      api.failReads = StateError('offline');

      hub.push(AppConstants.squadChangedEvent, [_squadId]);
      await settle();

      expect(container.read(activeSquadProvider).value, shown);
      expect(container.read(activeSquadProvider).hasError, isFalse);
      expect(container.read(squadsListProvider).value, isNotEmpty);
    });

    test('the handlers go when the connection does', () async {
      container.invalidate(squadLiveUpdatesProvider);
      await settle();
      container.read(squadLiveUpdatesProvider);
      expect(hub.handlers[AppConstants.squadChangedEvent], hasLength(1), reason: 'not one more per rebuild');
    });
  });

  test('the squad on screen stays as it was when a change is refused', () async {
    api.refuse = _refused('Squad is full. Cannot approve.');
    final container = ProviderContainer(overrides: [
      ...signedInOverrides,
      apiServiceProvider.overrideWithValue(api),
      activeSquadIdProvider.overrideWith(_ActiveId.new),
    ]);
    addTearDown(container.dispose);
    // It waits for the sign-in before fetching.
    await container.read(authProvider.future);
    final before = await container.read(activeSquadProvider.future);

    await expectLater(container.read(activeSquadProvider.notifier).approveMember(_squadId, 'new'), throwsA(isA<DioException>()));

    expect(container.read(activeSquadProvider).value, before);
    expect(container.read(activeSquadProvider).hasError, isFalse);
  });
}
