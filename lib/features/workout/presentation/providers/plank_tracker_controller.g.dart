// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'plank_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PlankTracker] for real-time plank form timing.

@ProviderFor(PlankTrackerController)
final plankTrackerControllerProvider = PlankTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PlankTracker] for real-time plank form timing.
final class PlankTrackerControllerProvider
    extends $NotifierProvider<PlankTrackerController, PlankSnapshot> {
  /// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
  /// [AngleSmoother], and [PlankTracker] for real-time plank form timing.
  PlankTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'plankTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$plankTrackerControllerHash();

  @$internal
  @override
  PlankTrackerController create() => PlankTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PlankSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PlankSnapshot>(value),
    );
  }
}

String _$plankTrackerControllerHash() =>
    r'28c9edb4ad66b49a8b759990665b2439bf311634';

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PlankTracker] for real-time plank form timing.

abstract class _$PlankTrackerController extends $Notifier<PlankSnapshot> {
  PlankSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PlankSnapshot, PlankSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PlankSnapshot, PlankSnapshot>,
              PlankSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
