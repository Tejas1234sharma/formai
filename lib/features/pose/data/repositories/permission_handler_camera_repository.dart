import 'package:permission_handler/permission_handler.dart' as ph;

import '../../domain/entities/camera_permission_state.dart';
import '../../domain/repositories/camera_permission_repository.dart';

/// [CameraPermissionRepository] backed by `permission_handler`.
class PermissionHandlerCameraRepository implements CameraPermissionRepository {
  const PermissionHandlerCameraRepository();

  @override
  Future<CameraPermissionState> checkStatus() async {
    final status = await ph.Permission.camera.status;
    return _mapStatus(status);
  }

  @override
  Future<CameraPermissionState> requestPermission() async {
    final status = await ph.Permission.camera.request();
    return _mapStatus(status);
  }

  @override
  Future<bool> openSettings() => ph.openAppSettings();

  CameraPermissionState _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted || status.isLimited) {
      return CameraPermissionState.granted;
    }
    if (status.isPermanentlyDenied) {
      return CameraPermissionState.permanentlyDenied;
    }
    if (status.isRestricted) {
      return CameraPermissionState.restricted;
    }
    if (status.isDenied) {
      return CameraPermissionState.denied;
    }
    return CameraPermissionState.unknown;
  }
}
