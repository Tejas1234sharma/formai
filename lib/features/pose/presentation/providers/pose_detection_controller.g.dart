// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pose_detection_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the injectable [PoseDetectorService] instance and disposes it
/// automatically when the pose screen is torn down.

@ProviderFor(poseDetectorService)
final poseDetectorServiceProvider = PoseDetectorServiceProvider._();

/// Provides the injectable [PoseDetectorService] instance and disposes it
/// automatically when the pose screen is torn down.

final class PoseDetectorServiceProvider
    extends
        $FunctionalProvider<
          PoseDetectorService,
          PoseDetectorService,
          PoseDetectorService
        >
    with $Provider<PoseDetectorService> {
  /// Provides the injectable [PoseDetectorService] instance and disposes it
  /// automatically when the pose screen is torn down.
  PoseDetectorServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'poseDetectorServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$poseDetectorServiceHash();

  @$internal
  @override
  $ProviderElement<PoseDetectorService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  PoseDetectorService create(Ref ref) {
    return poseDetectorService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PoseDetectorService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PoseDetectorService>(value),
    );
  }
}

String _$poseDetectorServiceHash() =>
    r'3be6dbf6dba2b9866cb8d08d02c9214f677c4ff7';

/// Manages camera frame streaming, throttling, ML Kit inference, and FPS
/// reporting for the `/pose` preview screen.

@ProviderFor(PoseDetectionController)
final poseDetectionControllerProvider = PoseDetectionControllerProvider._();

/// Manages camera frame streaming, throttling, ML Kit inference, and FPS
/// reporting for the `/pose` preview screen.
final class PoseDetectionControllerProvider
    extends $NotifierProvider<PoseDetectionController, PoseOverlayState> {
  /// Manages camera frame streaming, throttling, ML Kit inference, and FPS
  /// reporting for the `/pose` preview screen.
  PoseDetectionControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'poseDetectionControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$poseDetectionControllerHash();

  @$internal
  @override
  PoseDetectionController create() => PoseDetectionController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PoseOverlayState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PoseOverlayState>(value),
    );
  }
}

String _$poseDetectionControllerHash() =>
    r'5ad844046f3371b16ca7c2f87629a771556ae13b';

/// Manages camera frame streaming, throttling, ML Kit inference, and FPS
/// reporting for the `/pose` preview screen.

abstract class _$PoseDetectionController extends $Notifier<PoseOverlayState> {
  PoseOverlayState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PoseOverlayState, PoseOverlayState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PoseOverlayState, PoseOverlayState>,
              PoseOverlayState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
