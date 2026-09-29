import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';

/// A poke, or a reaction when it has an [emoji], that another member sent the user.
class SquadPoke {
  const SquadPoke({required this.squadId, required this.fromName, this.emoji});

  final String squadId;
  final String fromName;
  final String? emoji;

  factory SquadPoke.fromJson(Map<String, dynamic> json) => SquadPoke(
        squadId: json['squadId'] as String,
        fromName: json['fromName'] as String,
        emoji: json['emoji'] as String?,
      );
}

/// Pokes and reactions, both ways, over the app's own realtime connection — the one that is
/// always open. They went over a squad's chat connection, which the first poke from the
/// dashboard found not yet connected: the poke was lost and the app said it was sent. The state
/// is the last poke the user received; each is a new object, so listeners see every one.
final squadPokesProvider = NotifierProvider<SquadPokes, SquadPoke?>(SquadPokes.new);

class SquadPokes extends Notifier<SquadPoke?> {
  @override
  SquadPoke? build() {
    final connection = ref.watch(signalrConnectionProvider).value;
    if (connection != null) {
      void onPoke(List<Object?>? arguments) {
        final data = arguments?.firstOrNull;
        if (data is Map) state = SquadPoke.fromJson(Map<String, dynamic>.from(data));
      }

      connection.on(AppConstants.squadPokeReceivedEvent, onPoke);
      ref.onDispose(() => connection.off(AppConstants.squadPokeReceivedEvent, method: onPoke));
    }
    return null;
  }

  /// Pokes [targetUserId]; throws when there is no connection or the server refuses.
  Future<void> poke(String squadId, String targetUserId) =>
      _invoke(AppConstants.squadSendPokeMethod, [squadId, targetUserId]);

  /// Sends [targetUserId] an [emoji]; throws when there is no connection or the server refuses.
  Future<void> react(String squadId, String targetUserId, String emoji) =>
      _invoke(AppConstants.squadSendReactionMethod, [squadId, targetUserId, emoji]);

  Future<void> _invoke(String method, List<Object> args) async {
    final connection = await ref.read(signalrConnectionProvider.future);
    if (connection == null || connection.state != HubConnectionState.Connected) {
      throw StateError('Not connected');
    }
    await connection.invoke(method, args: args);
  }
}
