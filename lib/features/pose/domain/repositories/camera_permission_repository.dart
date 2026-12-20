import '../entities/camera_permission_state.dart';

/// Contract for querying and requesting camera permission.
abstract interface class CameraPermissionRepository {
  /// Returns the current camera permission status without prompting the user.
  Future<CameraPermissionState> checkStatus();

  /// Prompts the user for camera permission and returns the resulting status.
  Future<CameraPermissionState> requestPermission();

  /// Opens the platform app settings page so the user can grant permission.
  Future<bool> openSettings();
}
