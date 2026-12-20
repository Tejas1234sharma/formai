// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'camera_preview_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the [CameraPermissionRepository] implementation.

@ProviderFor(cameraPermissionRepository)
final cameraPermissionRepositoryProvider =
    CameraPermissionRepositoryProvider._();

/// Provides the [CameraPermissionRepository] implementation.

final class CameraPermissionRepositoryProvider
    extends
        $FunctionalProvider<
          CameraPermissionRepository,
          CameraPermissionRepository,
          CameraPermissionRepository
        >
    with $Provider<CameraPermissionRepository> {
  /// Provides the [CameraPermissionRepository] implementation.
  CameraPermissionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraPermissionRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraPermissionRepositoryHash();

  @$internal
  @override
  $ProviderElement<CameraPermissionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  CameraPermissionRepository create(Ref ref) {
    return cameraPermissionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraPermissionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraPermissionRepository>(value),
    );
  }
}

String _$cameraPermissionRepositoryHash() =>
    r'fee9261e9b4c048caeccbc3c73ebfe8d64ac3b8c';

/// Provides the [CameraService] implementation.

@ProviderFor(cameraService)
final cameraServiceProvider = CameraServiceProvider._();

/// Provides the [CameraService] implementation.

final class CameraServiceProvider
    extends $FunctionalProvider<CameraService, CameraService, CameraService>
    with $Provider<CameraService> {
  /// Provides the [CameraService] implementation.
  CameraServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraServiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraServiceHash();

  @$internal
  @override
  $ProviderElement<CameraService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CameraService create(Ref ref) {
    return cameraService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraService>(value),
    );
  }
}

String _$cameraServiceHash() => r'82dae2b92d06db1506e19a27bf0d72028db01c22';

/// Manages camera permission flow, preview initialization, lens switching,
/// and app lifecycle pause/resume for the pose camera screen.

@ProviderFor(CameraPreviewController)
final cameraPreviewControllerProvider = CameraPreviewControllerProvider._();

/// Manages camera permission flow, preview initialization, lens switching,
/// and app lifecycle pause/resume for the pose camera screen.
final class CameraPreviewControllerProvider
    extends $NotifierProvider<CameraPreviewController, CameraPreviewState> {
  /// Manages camera permission flow, preview initialization, lens switching,
  /// and app lifecycle pause/resume for the pose camera screen.
  CameraPreviewControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cameraPreviewControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cameraPreviewControllerHash();

  @$internal
  @override
  CameraPreviewController create() => CameraPreviewController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CameraPreviewState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CameraPreviewState>(value),
    );
  }
}

String _$cameraPreviewControllerHash() =>
    r'392211ed80006b6b2f0372c3783e3e6b57d45e75';

/// Manages camera permission flow, preview initialization, lens switching,
/// and app lifecycle pause/resume for the pose camera screen.

abstract class _$CameraPreviewController extends $Notifier<CameraPreviewState> {
  CameraPreviewState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<CameraPreviewState, CameraPreviewState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<CameraPreviewState, CameraPreviewState>,
              CameraPreviewState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
