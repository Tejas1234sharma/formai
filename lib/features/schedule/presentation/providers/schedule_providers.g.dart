// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'schedule_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Injectable reference date (override in tests for deterministic behavior).

@ProviderFor(scheduleToday)
final scheduleTodayProvider = ScheduleTodayProvider._();

/// Injectable reference date (override in tests for deterministic behavior).

final class ScheduleTodayProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Injectable reference date (override in tests for deterministic behavior).
  ScheduleTodayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scheduleTodayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scheduleTodayHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return scheduleToday(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$scheduleTodayHash() => r'3fd2790195955582211260012b03b3a35bcd59c9';

/// Repository abstraction backed by the shared Drift [AppDatabase].

@ProviderFor(scheduleRepository)
final scheduleRepositoryProvider = ScheduleRepositoryProvider._();

/// Repository abstraction backed by the shared Drift [AppDatabase].

final class ScheduleRepositoryProvider
    extends
        $FunctionalProvider<
          ScheduleRepository,
          ScheduleRepository,
          ScheduleRepository
        >
    with $Provider<ScheduleRepository> {
  /// Repository abstraction backed by the shared Drift [AppDatabase].
  ScheduleRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scheduleRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scheduleRepositoryHash();

  @$internal
  @override
  $ProviderElement<ScheduleRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ScheduleRepository create(Ref ref) {
    return scheduleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ScheduleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ScheduleRepository>(value),
    );
  }
}

String _$scheduleRepositoryHash() =>
    r'58a20e0720172f6993789d94676e3801bd123096';

/// Injectable local notification scheduler (override with a fake in tests).

@ProviderFor(reminderScheduler)
final reminderSchedulerProvider = ReminderSchedulerProvider._();

/// Injectable local notification scheduler (override with a fake in tests).

final class ReminderSchedulerProvider
    extends
        $FunctionalProvider<
          ReminderScheduler,
          ReminderScheduler,
          ReminderScheduler
        >
    with $Provider<ReminderScheduler> {
  /// Injectable local notification scheduler (override with a fake in tests).
  ReminderSchedulerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reminderSchedulerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reminderSchedulerHash();

  @$internal
  @override
  $ProviderElement<ReminderScheduler> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  ReminderScheduler create(Ref ref) {
    return reminderScheduler(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderScheduler value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderScheduler>(value),
    );
  }
}

String _$reminderSchedulerHash() => r'46968fb388f154cc0b8bd8a571084e54cf51b167';

/// Live stream of the weekly plan keyed by ISO weekday (`1..7`).

@ProviderFor(weekSchedule)
final weekScheduleProvider = WeekScheduleProvider._();

/// Live stream of the weekly plan keyed by ISO weekday (`1..7`).

final class WeekScheduleProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<int, ScheduledWorkout>>,
          Map<int, ScheduledWorkout>,
          Stream<Map<int, ScheduledWorkout>>
        >
    with
        $FutureModifier<Map<int, ScheduledWorkout>>,
        $StreamProvider<Map<int, ScheduledWorkout>> {
  /// Live stream of the weekly plan keyed by ISO weekday (`1..7`).
  WeekScheduleProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weekScheduleProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weekScheduleHash();

  @$internal
  @override
  $StreamProviderElement<Map<int, ScheduledWorkout>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<Map<int, ScheduledWorkout>> create(Ref ref) {
    return weekSchedule(ref);
  }
}

String _$weekScheduleHash() => r'd7bdaf14c211c39c5d7aa07f59bae420591ac789';

/// Today's planned workout, or `null` when today is not planned.

@ProviderFor(todayPlan)
final todayPlanProvider = TodayPlanProvider._();

/// Today's planned workout, or `null` when today is not planned.

final class TodayPlanProvider
    extends
        $FunctionalProvider<
          AsyncValue<ScheduledWorkout?>,
          AsyncValue<ScheduledWorkout?>,
          AsyncValue<ScheduledWorkout?>
        >
    with $Provider<AsyncValue<ScheduledWorkout?>> {
  /// Today's planned workout, or `null` when today is not planned.
  TodayPlanProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayPlanProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayPlanHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<ScheduledWorkout?>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AsyncValue<ScheduledWorkout?> create(Ref ref) {
    return todayPlan(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ScheduledWorkout?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ScheduledWorkout?>>(
        value,
      ),
    );
  }
}

String _$todayPlanHash() => r'99b6143c51594099e2c88c249174e5160dac1e9f';

/// Whether today's planned workout has been completed (by local date only).

@ProviderFor(todayCompleted)
final todayCompletedProvider = TodayCompletedProvider._();

/// Whether today's planned workout has been completed (by local date only).

final class TodayCompletedProvider extends $FunctionalProvider<bool, bool, bool>
    with $Provider<bool> {
  /// Whether today's planned workout has been completed (by local date only).
  TodayCompletedProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'todayCompletedProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$todayCompletedHash();

  @$internal
  @override
  $ProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  bool create(Ref ref) {
    return todayCompleted(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$todayCompletedHash() => r'5383910ca1c83bab7bf45c1ccf43f73b2c5d84b5';

/// Set of ISO weekdays (`1..7`) in the current week whose planned workout is
/// completed.

@ProviderFor(completedWeekdays)
final completedWeekdaysProvider = CompletedWeekdaysProvider._();

/// Set of ISO weekdays (`1..7`) in the current week whose planned workout is
/// completed.

final class CompletedWeekdaysProvider
    extends $FunctionalProvider<Set<int>, Set<int>, Set<int>>
    with $Provider<Set<int>> {
  /// Set of ISO weekdays (`1..7`) in the current week whose planned workout is
  /// completed.
  CompletedWeekdaysProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'completedWeekdaysProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$completedWeekdaysHash();

  @$internal
  @override
  $ProviderElement<Set<int>> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Set<int> create(Ref ref) {
    return completedWeekdays(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<int>>(value),
    );
  }
}

String _$completedWeekdaysHash() => r'ef9adeed53fd5b5ff8033ab6d2738b36d5ea9396';

/// Coordinates saving/clearing day plans and rescheduling reminders.

@ProviderFor(ScheduleController)
final scheduleControllerProvider = ScheduleControllerProvider._();

/// Coordinates saving/clearing day plans and rescheduling reminders.
final class ScheduleControllerProvider
    extends $NotifierProvider<ScheduleController, void> {
  /// Coordinates saving/clearing day plans and rescheduling reminders.
  ScheduleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'scheduleControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$scheduleControllerHash();

  @$internal
  @override
  ScheduleController create() => ScheduleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$scheduleControllerHash() =>
    r'87349e8951ece60d18325776a247f55ea172f2cf';

/// Coordinates saving/clearing day plans and rescheduling reminders.

abstract class _$ScheduleController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
