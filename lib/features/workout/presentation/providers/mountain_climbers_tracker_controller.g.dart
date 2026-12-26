// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mountain_climbers_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [MountainClimbersFormChecker],
/// [MountainClimbersSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [MountainClimbersRepCounter].

@ProviderFor(MountainClimbersTrackerController)
final mountainClimbersTrackerControllerProvider =
    MountainClimbersTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [MountainClimbersFormChecker],
/// [MountainClimbersSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [MountainClimbersRepCounter].
final class MountainClimbersTrackerControllerProvider
    extends
        $NotifierProvider<
          MountainClimbersTrackerController,
          MountainClimbersSnapshot
        > {
  /// Connects live [PoseDetectionResult] frames to [MountainClimbersFormChecker],
  /// [MountainClimbersSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
  /// [MountainClimbersRepCounter].
  MountainClimbersTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'mountainClimbersTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$mountainClimbersTrackerControllerHash();

  @$internal
  @override
  MountainClimbersTrackerController create() =>
      MountainClimbersTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MountainClimbersSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MountainClimbersSnapshot>(value),
    );
  }
}

String _$mountainClimbersTrackerControllerHash() =>
    r'0000000000000000000000000000000000000000';

/// Connects live [PoseDetectionResult] frames to [MountainClimbersFormChecker],
/// [MountainClimbersSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [MountainClimbersRepCounter].

abstract class _$MountainClimbersTrackerController
    extends $Notifier<MountainClimbersSnapshot> {
  MountainClimbersSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<MountainClimbersSnapshot, MountainClimbersSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MountainClimbersSnapshot, MountainClimbersSnapshot>,
              MountainClimbersSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
