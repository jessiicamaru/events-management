import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:habit_tracker/core/network/signalr_provider.dart';
import 'package:habit_tracker/core/utils/app_constants.dart';
import 'package:habit_tracker/features/squads/presentation/providers/squad_provider.dart';

/// Keeps the squad screens in step with what other members do. When the server says a squad
/// changed — someone joined, was approved or removed, the leader or the settings changed
/// (`SquadChanged`), or its calendar did, a check-in and its XP included (`SquadCalendarUpdated`)
/// — the squad list, the user's pending requests and the squad shown are fetched again, quietly.
/// They were fetched only when first opened, so a leader never saw a new request arrive and an
/// approved member saw their squad only after restarting the app.
final squadLiveUpdatesProvider = Provider<void>((ref) {
  final connection = ref.watch(signalrConnectionProvider).value;
  if (connection == null) return;

  void onChanged(List<Object?>? arguments) {
    final squadId = arguments?.firstOrNull;
    ref.read(squadsListProvider.notifier).reload();
    ref.read(pendingSquadRequestsProvider.notifier).reload();
    if (squadId is String) ref.read(activeSquadProvider.notifier).reload(squadId);
  }

  for (final event in [AppConstants.squadChangedEvent, AppConstants.squadCalendarUpdatedEvent]) {
    connection.on(event, onChanged);
    ref.onDispose(() => connection.off(event, method: onChanged));
  }
});
