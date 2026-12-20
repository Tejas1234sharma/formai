// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'squat_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [AngleSmoother] and
/// [SquatRepCounter] for real-time squat rep counting.

@ProviderFor(SquatTrackerController)
final squatTrackerControllerProvider = SquatTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [AngleSmoother] and
/// [SquatRepCounter] for real-time squat rep counting.
final class SquatTrackerControllerProvider
    extends $NotifierProvider<SquatTrackerController, SquatSnapshot> {
  /// Connects live [PoseDetectionResult] frames to [AngleSmoother] and
  /// [SquatRepCounter] for real-time squat rep counting.
  SquatTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'squatTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$squatTrackerControllerHash();

  @$internal
  @override
  SquatTrackerController create() => SquatTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SquatSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SquatSnapshot>(value),
    );
  }
}

String _$squatTrackerControllerHash() =>
    r'a1b0e03a722376ccf52fa3821c9f76f14306148e';

/// Connects live [PoseDetectionResult] frames to [AngleSmoother] and
/// [SquatRepCounter] for real-time squat rep counting.

abstract class _$SquatTrackerController extends $Notifier<SquatSnapshot> {
  SquatSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SquatSnapshot, SquatSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SquatSnapshot, SquatSnapshot>,
              SquatSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
