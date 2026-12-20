import 'package:freezed_annotation/freezed_annotation.dart';

import '../../data/datasources/camera_service.dart';
import '../../domain/entities/camera_lens.dart';

part 'camera_preview_state.freezed.dart';

/// UI states for the camera preview screen (no pose detection yet).
@freezed
sealed class CameraPreviewState with _$CameraPreviewState {
  /// Checking existing OS camera permission status.
  const factory CameraPreviewState.checkingPermission() =
      CameraCheckingPermission;

  /// Showing the privacy-first explanation before requesting OS permission.
  const factory CameraPreviewState.explanation() = CameraPermissionExplanation;

  /// Camera permission was denied (optionally permanently / restricted).
  const factory CameraPreviewState.permissionDenied({
    required bool isPermanentlyDenied,
    required bool isRestricted,
  }) = CameraPermissionDenied;

  /// Opening and initializing camera hardware.
  const factory CameraPreviewState.initializing({
    required CameraLens targetLens,
  }) = CameraInitializing;

  /// Live camera preview is active and ready.
  const factory CameraPreviewState.ready({
    required CameraSession session,
    required CameraLens activeLens,
    required bool canSwitchCamera,
    @Default(false) bool isSwitching,
  }) = CameraReady;

  /// Recoverable camera initialization or hardware error.
  const factory CameraPreviewState.error({required String message}) =
      CameraPreviewError;
}
