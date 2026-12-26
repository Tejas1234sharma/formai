// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'jumping_jacks_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [JumpingJacksFormChecker],
/// [JumpingJacksSetupFlow], [AdaptiveAngleSmoother], and
/// [JumpingJacksRepCounter].

@ProviderFor(JumpingJacksTrackerController)
final jumpingJacksTrackerControllerProvider =
    JumpingJacksTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [JumpingJacksFormChecker],
/// [JumpingJacksSetupFlow], [AdaptiveAngleSmoother], and
/// [JumpingJacksRepCounter].
final class JumpingJacksTrackerControllerProvider
    extends
        $NotifierProvider<
          JumpingJacksTrackerController,
          JumpingJacksSnapshot
        > {
  /// Connects live [PoseDetectionResult] frames to [JumpingJacksFormChecker],
  /// [JumpingJacksSetupFlow], [AdaptiveAngleSmoother], and
  /// [JumpingJacksRepCounter].
  JumpingJacksTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'jumpingJacksTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$jumpingJacksTrackerControllerHash();

  @$internal
  @override
  JumpingJacksTrackerController create() => JumpingJacksTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(JumpingJacksSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<JumpingJacksSnapshot>(value),
    );
  }
}

String _$jumpingJacksTrackerControllerHash() =>
    r'0000000000000000000000000000000000000000';

/// Connects live [PoseDetectionResult] frames to [JumpingJacksFormChecker],
/// [JumpingJacksSetupFlow], [AdaptiveAngleSmoother], and
/// [JumpingJacksRepCounter].

abstract class _$JumpingJacksTrackerController
    extends $Notifier<JumpingJacksSnapshot> {
  JumpingJacksSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<JumpingJacksSnapshot, JumpingJacksSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<JumpingJacksSnapshot, JumpingJacksSnapshot>,
              JumpingJacksSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
