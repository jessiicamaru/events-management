// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'squad_sessions_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Goes up whenever a squad calendar may have changed — the server says so over SignalR,
/// or this app just changed one — so everything that shows one reloads.
///
/// One listener for the whole app: `off` by method name alone would remove every other
/// provider's handler for it too, so each handler is removed by reference.

@ProviderFor(SquadCalendarVersion)
final squadCalendarVersionProvider = SquadCalendarVersionProvider._();

/// Goes up whenever a squad calendar may have changed — the server says so over SignalR,
/// or this app just changed one — so everything that shows one reloads.
///
/// One listener for the whole app: `off` by method name alone would remove every other
/// provider's handler for it too, so each handler is removed by reference.
final class SquadCalendarVersionProvider
    extends $NotifierProvider<SquadCalendarVersion, int> {
  /// Goes up whenever a squad calendar may have changed — the server says so over SignalR,
  /// or this app just changed one — so everything that shows one reloads.
  ///
  /// One listener for the whole app: `off` by method name alone would remove every other
  /// provider's handler for it too, so each handler is removed by reference.
  SquadCalendarVersionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'squadCalendarVersionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$squadCalendarVersionHash();

  @$internal
  @override
  SquadCalendarVersion create() => SquadCalendarVersion();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$squadCalendarVersionHash() =>
    r'2ce36918c13e64fb483be392e95ee8167c78d770';

/// Goes up whenever a squad calendar may have changed — the server says so over SignalR,
/// or this app just changed one — so everything that shows one reloads.
///
/// One listener for the whole app: `off` by method name alone would remove every other
/// provider's handler for it too, so each handler is removed by reference.

abstract class _$SquadCalendarVersion extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// The sessions of every squad the user belongs to, over the range the calendar shows.
///
/// Kept apart from `eventsProvider` on purpose: that one also feeds reminders, the home
/// screen widgets and personal stats, none of which are about a squad's calendar.

@ProviderFor(SquadSessionsNotifier)
final squadSessionsProvider = SquadSessionsNotifierProvider._();

/// The sessions of every squad the user belongs to, over the range the calendar shows.
///
/// Kept apart from `eventsProvider` on purpose: that one also feeds reminders, the home
/// screen widgets and personal stats, none of which are about a squad's calendar.
final class SquadSessionsNotifierProvider
    extends $AsyncNotifierProvider<SquadSessionsNotifier, List<SquadSession>> {
  /// The sessions of every squad the user belongs to, over the range the calendar shows.
  ///
  /// Kept apart from `eventsProvider` on purpose: that one also feeds reminders, the home
  /// screen widgets and personal stats, none of which are about a squad's calendar.
  SquadSessionsNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'squadSessionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$squadSessionsNotifierHash();

  @$internal
  @override
  SquadSessionsNotifier create() => SquadSessionsNotifier();
}

String _$squadSessionsNotifierHash() =>
    r'6a590307911b20e02a0c6c51da9a77ba9b0e70e5';

/// The sessions of every squad the user belongs to, over the range the calendar shows.
///
/// Kept apart from `eventsProvider` on purpose: that one also feeds reminders, the home
/// screen widgets and personal stats, none of which are about a squad's calendar.

abstract class _$SquadSessionsNotifier
    extends $AsyncNotifier<List<SquadSession>> {
  FutureOr<List<SquadSession>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<SquadSession>>, List<SquadSession>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<SquadSession>>, List<SquadSession>>,
              AsyncValue<List<SquadSession>>,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

/// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.

@ProviderFor(squadUpcoming)
final squadUpcomingProvider = SquadUpcomingFamily._();

/// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.

final class SquadUpcomingProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SquadSession>>,
          List<SquadSession>,
          FutureOr<List<SquadSession>>
        >
    with
        $FutureModifier<List<SquadSession>>,
        $FutureProvider<List<SquadSession>> {
  /// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.
  SquadUpcomingProvider._({
    required SquadUpcomingFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'squadUpcomingProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$squadUpcomingHash();

  @override
  String toString() {
    return r'squadUpcomingProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<SquadSession>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SquadSession>> create(Ref ref) {
    final argument = this.argument as String;
    return squadUpcoming(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is SquadUpcomingProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$squadUpcomingHash() => r'af35aae1c51cace295c7a0db4fa9d4f827bd22cd';

/// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.

final class SquadUpcomingFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<SquadSession>>, String> {
  SquadUpcomingFamily._()
    : super(
        retry: null,
        name: r'squadUpcomingProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// One squad's sessions from today for [AppConstants.squadUpcomingDays] days, for its screen.

  SquadUpcomingProvider call(String squadId) =>
      SquadUpcomingProvider._(argument: squadId, from: this);

  @override
  String toString() => r'squadUpcomingProvider';
}

/// Kept alive: a widget reads it once and calls it later, after an await — an auto-disposed
/// one would be gone by then, and so would the [Ref] it acts through.

@ProviderFor(squadCalendarActions)
final squadCalendarActionsProvider = SquadCalendarActionsProvider._();

/// Kept alive: a widget reads it once and calls it later, after an await — an auto-disposed
/// one would be gone by then, and so would the [Ref] it acts through.

final class SquadCalendarActionsProvider
    extends
        $FunctionalProvider<
          SquadCalendarActions,
          SquadCalendarActions,
          SquadCalendarActions
        >
    with $Provider<SquadCalendarActions> {
  /// Kept alive: a widget reads it once and calls it later, after an await — an auto-disposed
  /// one would be gone by then, and so would the [Ref] it acts through.
  SquadCalendarActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'squadCalendarActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$squadCalendarActionsHash();

  @$internal
  @override
  $ProviderElement<SquadCalendarActions> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SquadCalendarActions create(Ref ref) {
    return squadCalendarActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SquadCalendarActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SquadCalendarActions>(value),
    );
  }
}

String _$squadCalendarActionsHash() =>
    r'7c5c5fb231b338c7592085a0e444ecb2aa0d9149';
