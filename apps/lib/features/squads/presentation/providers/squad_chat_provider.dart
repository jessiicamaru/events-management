import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:habit_tracker/core/network/api_service.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/auth/presentation/providers/auth_provider.dart';
import 'package:habit_tracker/features/squads/domain/models/squad_model.dart';

class SquadChatState {
  final List<SquadChatMessageModel> messages;
  final bool isConnecting;

  /// The chat can send: it is connected and in the squad's group.
  final bool isConnected;
  final String? error;

  const SquadChatState({
    this.messages = const [],
    this.isConnecting = false,
    this.isConnected = false,
    this.error,
  });

  /// [error] is replaced, not kept, so a reconnection can clear it.
  SquadChatState copyWith({
    List<SquadChatMessageModel>? messages,
    bool? isConnecting,
    bool? isConnected,
    String? error,
  }) {
    return SquadChatState(
      messages: messages ?? this.messages,
      isConnecting: isConnecting ?? this.isConnecting,
      isConnected: isConnected ?? this.isConnected,
      error: error,
    );
  }
}

/// A squad's live chat as its screen uses it: the messages and connection state to show, and a
/// way to send.
abstract class SquadChat implements ValueListenable<SquadChatState> {
  /// Sends [text]; throws when the chat is not connected or the server refuses it.
  Future<void> sendMessage(String text);
}

/// One squad's live chat, open while its screen is: the connection closes, and leaves the squad's
/// group, when nothing watches it any more. It used to stay open for the rest of the session,
/// leaving the squad included.
final squadChatProvider = Provider.autoDispose.family<SquadChat, String>((
  ref,
  squadId,
) {
  ref.watch(authProvider);
  return SquadChatNotifier(ref, squadId);
});

class SquadChatNotifier extends ValueNotifier<SquadChatState> implements SquadChat {
  final Ref ref;
  final String squadId;
  HubConnection? _connection;
  bool _isDisposed = false;

  SquadChatNotifier(this.ref, this.squadId) : super(const SquadChatState(isConnecting: true)) {
    _init();
    ref.onDispose(() {
      _isDisposed = true;
      _disconnect();
    });
  }

  void _set(SquadChatState next) {
    if (!_isDisposed) value = next;
  }

  Future<void> _loadHistory() async {
    final history = await ref.read(apiServiceProvider).fetchChatHistory(squadId);
    _set(value.copyWith(messages: history, error: value.error));
  }

  Future<void> _init() async {
    final api = ref.read(apiServiceProvider);

    try {
      await _loadHistory();
      _set(value.copyWith(isConnecting: false));

      final hubUrl = api.dio.options.baseUrl.replaceAll('/api/v1', '/socialHub');
      _connection = HubConnectionBuilder()
          .withUrl(
            hubUrl,
            options: HttpConnectionOptions(
              accessTokenFactory: () async {
                final token = await ref.read(authProvider.future);
                return token ?? '';
              },
            ),
          )
          // Without it, one dropped connection lost every later message until the app restarted.
          .withAutomaticReconnect()
          .build();

      _connection!.onreconnecting(({error}) {
        _set(value.copyWith(isConnected: false, error: error?.toString() ?? 'Reconnecting'));
      });
      _connection!.onreconnected(({connectionId}) async {
        // A new connection is in no group, and messages sent meanwhile were missed.
        try {
          await _connection?.invoke(AppConstants.squadJoinChatMethod, args: [squadId]);
          await _loadHistory();
          _set(value.copyWith(isConnected: true));
        } catch (e) {
          _set(value.copyWith(isConnected: false, error: e.toString()));
        }
      });
      _connection!.onclose(({error}) {
        _set(value.copyWith(isConnected: false, error: error?.toString() ?? 'Disconnected'));
      });

      _connection!.on(AppConstants.squadMessageReceivedEvent, (arguments) {
        if (arguments == null || arguments.isEmpty || _isDisposed) return;
        try {
          final msg = SquadChatMessageModel.fromJson(Map<String, dynamic>.from(arguments.first as Map));
          if (value.messages.any((m) => m.id == msg.id)) return;
          _set(value.copyWith(messages: [...value.messages, msg], isConnected: value.isConnected, error: value.error));
        } catch (e) {
          debugPrint('Error parsing chat message: $e');
        }
      });

      await _connection!.start();
      await _connection!.invoke(AppConstants.squadJoinChatMethod, args: [squadId]);
      _set(value.copyWith(isConnected: true));
    } catch (e) {
      _set(value.copyWith(isConnecting: false, isConnected: false, error: e.toString()));
    }
  }

  @override
  Future<void> sendMessage(String text) async {
    final connection = _connection;
    if (connection == null || connection.state != HubConnectionState.Connected) {
      throw StateError('Chat is not connected');
    }
    await connection.invoke(AppConstants.squadSendMessageMethod, args: [squadId, text]);
  }

  Future<void> _disconnect() async {
    final connection = _connection;
    _connection = null;
    await connection?.stop();
  }
}
