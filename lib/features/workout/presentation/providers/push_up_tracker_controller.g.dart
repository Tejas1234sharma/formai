// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'push_up_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Holds the currently selected live-tracked exercise on the `/pose` screen.
///
/// Kept alive so selecting an exercise from the detail screen persists into
/// the `/pose` route when navigating.

@ProviderFor(SelectedExercise)
final selectedExerciseProvider = SelectedExerciseProvider._();

/// Holds the currently selected live-tracked exercise on the `/pose` screen.
///
/// Kept alive so selecting an exercise from the detail screen persists into
/// the `/pose` route when navigating.
final class SelectedExerciseProvider
    extends $NotifierProvider<SelectedExercise, WorkoutExercise> {
  /// Holds the currently selected live-tracked exercise on the `/pose` screen.
  ///
  /// Kept alive so selecting an exercise from the detail screen persists into
  /// the `/pose` route when navigating.
  SelectedExerciseProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'selectedExerciseProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$selectedExerciseHash();

  @$internal
  @override
  SelectedExercise create() => SelectedExercise();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WorkoutExercise value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WorkoutExercise>(value),
    );
  }
}

String _$selectedExerciseHash() => r'7bb859b119fd6c69e2586d379a451298f11e22c0';

/// Holds the currently selected live-tracked exercise on the `/pose` screen.
///
/// Kept alive so selecting an exercise from the detail screen persists into
/// the `/pose` route when navigating.

abstract class _$SelectedExercise extends $Notifier<WorkoutExercise> {
  WorkoutExercise build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<WorkoutExercise, WorkoutExercise>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<WorkoutExercise, WorkoutExercise>,
              WorkoutExercise,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PushUpRepCounter] for real-time push-up rep counting.

@ProviderFor(PushUpTrackerController)
final pushUpTrackerControllerProvider = PushUpTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PushUpRepCounter] for real-time push-up rep counting.
final class PushUpTrackerControllerProvider
    extends $NotifierProvider<PushUpTrackerController, PushUpSnapshot> {
  /// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
  /// [AngleSmoother], and [PushUpRepCounter] for real-time push-up rep counting.
  PushUpTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pushUpTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pushUpTrackerControllerHash();

  @$internal
  @override
  PushUpTrackerController create() => PushUpTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PushUpSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PushUpSnapshot>(value),
    );
  }
}

String _$pushUpTrackerControllerHash() =>
    r'e64ee124b235585c8130ec78793094f3248b4b74';

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PushUpRepCounter] for real-time push-up rep counting.

abstract class _$PushUpTrackerController extends $Notifier<PushUpSnapshot> {
  PushUpSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PushUpSnapshot, PushUpSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PushUpSnapshot, PushUpSnapshot>,
              PushUpSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
