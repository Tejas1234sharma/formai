import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/camera_service.dart';
import '../../data/repositories/permission_handler_camera_repository.dart';
import '../../domain/entities/camera_lens.dart';
import '../../domain/entities/camera_permission_state.dart';
import '../../domain/repositories/camera_permission_repository.dart';
import 'camera_preview_state.dart';

part 'camera_preview_controller.g.dart';

/// Provides the [CameraPermissionRepository] implementation.
@riverpod
CameraPermissionRepository cameraPermissionRepository(Ref ref) {
  return const PermissionHandlerCameraRepository();
}

/// Provides the [CameraService] implementation.
@riverpod
CameraService cameraService(Ref ref) {
  return DeviceCameraService();
}

/// Manages camera permission flow, preview initialization, lens switching,
/// and app lifecycle pause/resume for the pose camera screen.
@riverpod
class CameraPreviewController extends _$CameraPreviewController {
  CameraSession? _activeSession;
  List<CameraLens> _availableLenses = const [];
  CameraLens _preferredLens = CameraLens.front;
  bool _pausedWhileActive = false;
  int _operationVersion = 0;

  @override
  CameraPreviewState build() {
    _activeSession = null;
    _availableLenses = const [];
    _preferredLens = CameraLens.front;
    _pausedWhileActive = false;
    _operationVersion = 0;

    ref.onDispose(() {
      _operationVersion++;
      final session = _activeSession;
      _activeSession = null;
      if (session != null) {
        unawaited(session.dispose());
      }
    });

    unawaited(_checkInitialPermission());
    return const CameraPreviewState.checkingPermission();
  }

  /// Requests OS camera permission after the user confirms the explanation.
  Future<void> requestCameraPermission() async {
    final version = ++_operationVersion;
    state = const CameraPreviewState.checkingPermission();

    final permissionRepo = ref.read(cameraPermissionRepositoryProvider);
    final status = await permissionRepo.requestPermission();
    if (!_isCurrent(version)) return;

    await _handleRequestedPermission(status, version);
  }

  /// Opens platform app settings so the user can enable camera permission.
  Future<void> openAppSettings() {
    return ref.read(cameraPermissionRepositoryProvider).openSettings();
  }

  /// Re-checks permission and retries opening the camera.
  Future<void> retry() async {
    final version = ++_operationVersion;
    state = const CameraPreviewState.checkingPermission();

    final permissionRepo = ref.read(cameraPermissionRepositoryProvider);
    final status = await permissionRepo.checkStatus();
    if (!_isCurrent(version)) return;

    if (status == CameraPermissionState.granted) {
      await _openCamera(_preferredLens, version);
    } else if (status == CameraPermissionState.permanentlyDenied ||
        status == CameraPermissionState.restricted) {
      state = CameraPreviewState.permissionDenied(
        isPermanentlyDenied: status == CameraPermissionState.permanentlyDenied,
        isRestricted: status == CameraPermissionState.restricted,
      );
    } else {
      state = const CameraPreviewState.explanation();
    }
  }

  /// Switches between front and back cameras when both are available.
  Future<void> switchCamera() async {
    final current = state;
    if (current is! CameraReady ||
        !current.canSwitchCamera ||
        current.isSwitching) {
      return;
    }

    final targetLens = current.activeLens.opposite;
    if (!_availableLenses.contains(targetLens)) return;

    final version = ++_operationVersion;
    state = CameraPreviewState.initializing(targetLens: targetLens);

    await _disposeActiveSession();
    if (!_isCurrent(version)) return;

    await _openCamera(targetLens, version);
  }

  /// Releases camera hardware when the app moves out of the foreground.
  Future<void> pauseCamera() async {
    final current = state;
    if (current is! CameraReady && current is! CameraInitializing) {
      return;
    }

    _pausedWhileActive = true;
    _operationVersion++;
    state = CameraPreviewState.initializing(targetLens: _preferredLens);
    await _disposeActiveSession();
  }

  /// Restores the camera after returning to the foreground, or picks up
  /// permission newly granted from system settings.
  Future<void> resumeCamera() async {
    final current = state;

    if (_pausedWhileActive) {
      _pausedWhileActive = false;
      final version = ++_operationVersion;
      final status = await ref
          .read(cameraPermissionRepositoryProvider)
          .checkStatus();
      if (!_isCurrent(version)) return;

      if (status == CameraPermissionState.granted) {
        await _openCamera(_preferredLens, version);
      } else {
        state = _deniedStateFor(status);
      }
      return;
    }

    if (current is CameraPermissionDenied &&
        (current.isPermanentlyDenied || current.isRestricted)) {
      final version = ++_operationVersion;
      final status = await ref
          .read(cameraPermissionRepositoryProvider)
          .checkStatus();
      if (!_isCurrent(version)) return;

      if (status == CameraPermissionState.granted) {
        await _openCamera(_preferredLens, version);
      }
    }
  }

  Future<void> _checkInitialPermission() async {
    final version = _operationVersion;
    final status = await ref
        .read(cameraPermissionRepositoryProvider)
        .checkStatus();
    if (!_isCurrent(version)) return;

    switch (status) {
      case CameraPermissionState.granted:
        await _openCamera(_preferredLens, version);
      case CameraPermissionState.permanentlyDenied:
        state = const CameraPreviewState.permissionDenied(
          isPermanentlyDenied: true,
          isRestricted: false,
        );
      case CameraPermissionState.restricted:
        state = const CameraPreviewState.permissionDenied(
          isPermanentlyDenied: false,
          isRestricted: true,
        );
      case CameraPermissionState.unknown:
      case CameraPermissionState.denied:
        state = const CameraPreviewState.explanation();
    }
  }

  Future<void> _handleRequestedPermission(
    CameraPermissionState status,
    int version,
  ) async {
    switch (status) {
      case CameraPermissionState.granted:
        await _openCamera(_preferredLens, version);
      case CameraPermissionState.denied:
      case CameraPermissionState.unknown:
      case CameraPermissionState.permanentlyDenied:
      case CameraPermissionState.restricted:
        state = _deniedStateFor(status);
    }
  }

  CameraPreviewState _deniedStateFor(CameraPermissionState status) {
    return CameraPreviewState.permissionDenied(
      isPermanentlyDenied: status == CameraPermissionState.permanentlyDenied,
      isRestricted: status == CameraPermissionState.restricted,
    );
  }

  Future<void> _openCamera(CameraLens requestedLens, int version) async {
    state = CameraPreviewState.initializing(targetLens: requestedLens);

    final cameraService = ref.read(cameraServiceProvider);
    try {
      final lenses = await cameraService.getAvailableLenses();
      if (!_isCurrent(version)) return;

      if (lenses.isEmpty) {
        state = const CameraPreviewState.error(
          message: 'No camera was found on this device.',
        );
        return;
      }

      _availableLenses = lenses;
      final resolvedLens = lenses.contains(requestedLens)
          ? requestedLens
          : lenses.first;

      final session = await cameraService.openCamera(resolvedLens);
      if (!_isCurrent(version)) {
        await session.dispose();
        return;
      }

      _activeSession = session;
      _preferredLens = session.lens;
      final canSwitch =
          lenses.contains(CameraLens.front) && lenses.contains(CameraLens.back);

      state = CameraPreviewState.ready(
        session: session,
        activeLens: session.lens,
        canSwitchCamera: canSwitch,
      );
    } catch (error) {
      if (!_isCurrent(version)) return;
      state = CameraPreviewState.error(
        message: 'Could not start the camera. Please try again. ($error)',
      );
    }
  }

  Future<void> _disposeActiveSession() async {
    final session = _activeSession;
    _activeSession = null;
    if (session != null) {
      await session.dispose();
    }
  }

  bool _isCurrent(int version) => ref.mounted && _operationVersion == version;
}
