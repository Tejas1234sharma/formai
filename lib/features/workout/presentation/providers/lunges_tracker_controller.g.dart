// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lunges_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [LungesFormChecker],
/// [LungesSetupFlow], [AngleSmoother], and [LungesRepCounter].

@ProviderFor(LungesTrackerController)
final lungesTrackerControllerProvider = LungesTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [LungesFormChecker],
/// [LungesSetupFlow], [AngleSmoother], and [LungesRepCounter].
final class LungesTrackerControllerProvider
    extends $NotifierProvider<LungesTrackerController, LungesSnapshot> {
  /// Connects live [PoseDetectionResult] frames to [LungesFormChecker],
  /// [LungesSetupFlow], [AngleSmoother], and [LungesRepCounter].
  LungesTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lungesTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lungesTrackerControllerHash();

  @$internal
  @override
  LungesTrackerController create() => LungesTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LungesSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LungesSnapshot>(value),
    );
  }
}

String _$lungesTrackerControllerHash() =>
    r'0000000000000000000000000000000000000000';

/// Connects live [PoseDetectionResult] frames to [LungesFormChecker],
/// [LungesSetupFlow], [AngleSmoother], and [LungesRepCounter].

abstract class _$LungesTrackerController extends $Notifier<LungesSnapshot> {
  LungesSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LungesSnapshot, LungesSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LungesSnapshot, LungesSnapshot>,
              LungesSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
