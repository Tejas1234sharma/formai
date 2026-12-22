// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'history_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// App-wide Drift SQLite database instance.

@ProviderFor(appDatabase)
final appDatabaseProvider = AppDatabaseProvider._();

/// App-wide Drift SQLite database instance.

final class AppDatabaseProvider
    extends $FunctionalProvider<AppDatabase, AppDatabase, AppDatabase>
    with $Provider<AppDatabase> {
  /// App-wide Drift SQLite database instance.
  AppDatabaseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appDatabaseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appDatabaseHash();

  @$internal
  @override
  $ProviderElement<AppDatabase> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AppDatabase create(Ref ref) {
    return appDatabase(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppDatabase value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppDatabase>(value),
    );
  }
}

String _$appDatabaseHash() => r'b365a9b813ebcce079ba1acd59613771ada6cfd9';

/// Repository abstraction consumed by the UI and `/pose` save flow.

@ProviderFor(workoutHistoryRepository)
final workoutHistoryRepositoryProvider = WorkoutHistoryRepositoryProvider._();

/// Repository abstraction consumed by the UI and `/pose` save flow.

final class WorkoutHistoryRepositoryProvider
    extends
        $FunctionalProvider<
          WorkoutHistoryRepository,
          WorkoutHistoryRepository,
          WorkoutHistoryRepository
        >
    with $Provider<WorkoutHistoryRepository> {
  /// Repository abstraction consumed by the UI and `/pose` save flow.
  WorkoutHistoryRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutHistoryRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutHistoryRepositoryHash();

  @$internal
  @override
  $ProviderElement<WorkoutHistoryRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  WorkoutHistoryRepository create(Ref ref) {
    return workoutHistoryRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutHistoryRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutHistoryRepository>(value),
    );
  }
}

String _$workoutHistoryRepositoryHash() =>
    r'de8f3e17667379020c7b0434a35a038ba74f1f78';

/// Live stream of all locally stored workout sessions, newest first.

@ProviderFor(workoutSessions)
final workoutSessionsProvider = WorkoutSessionsProvider._();

/// Live stream of all locally stored workout sessions, newest first.

final class WorkoutSessionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<WorkoutSessionRecord>>,
          List<WorkoutSessionRecord>,
          Stream<List<WorkoutSessionRecord>>
        >
    with
        $FutureModifier<List<WorkoutSessionRecord>>,
        $StreamProvider<List<WorkoutSessionRecord>> {
  /// Live stream of all locally stored workout sessions, newest first.
  WorkoutSessionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'workoutSessionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$workoutSessionsHash();

  @$internal
  @override
  $StreamProviderElement<List<WorkoutSessionRecord>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<WorkoutSessionRecord>> create(Ref ref) {
    return workoutSessions(ref);
  }
}

String _$workoutSessionsHash() => r'db93ba1a6a9fcde4367eabe0d2ce8e294182745a';

/// Aggregated statistics and day-grouped history derived from [workoutSessions].

@ProviderFor(historySummary)
final historySummaryProvider = HistorySummaryProvider._();

/// Aggregated statistics and day-grouped history derived from [workoutSessions].

final class HistorySummaryProvider
    extends
        $FunctionalProvider<
          AsyncValue<HistorySummary>,
          AsyncValue<HistorySummary>,
          AsyncValue<HistorySummary>
        >
    with $Provider<AsyncValue<HistorySummary>> {
  /// Aggregated statistics and day-grouped history derived from [workoutSessions].
  HistorySummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'historySummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$historySummaryHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<HistorySummary>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<HistorySummary> create(Ref ref) {
    return historySummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<HistorySummary> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<HistorySummary>>(value),
    );
  }
}

String _$historySummaryHash() => r'1e0924af2f6c21c6ece8c7b9b44f4150f9eaf865';

/// Current and best workout streaks derived from [historySummaryProvider].

@ProviderFor(streakSummary)
final streakSummaryProvider = StreakSummaryProvider._();

/// Current and best workout streaks derived from [historySummaryProvider].

final class StreakSummaryProvider
    extends $FunctionalProvider<StreakSummary, StreakSummary, StreakSummary>
    with $Provider<StreakSummary> {
  /// Current and best workout streaks derived from [historySummaryProvider].
  StreakSummaryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'streakSummaryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$streakSummaryHash();

  @$internal
  @override
  $ProviderElement<StreakSummary> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  StreakSummary create(Ref ref) {
    return streakSummary(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StreakSummary value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StreakSummary>(value),
    );
  }
}

String _$streakSummaryHash() => r'90f87b1056f94dd4d6f74497db5151c30fdd9bca';
