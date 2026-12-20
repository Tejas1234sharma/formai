import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/camera_lens.dart';

/// Active camera preview session wrapper so callers and tests stay decoupled
/// from concrete [CameraController] instances.
abstract interface class CameraSession {
  CameraLens get lens;

  /// Width-to-height aspect ratio reported by the camera sensor in landscape.
  double get aspectRatio;

  /// Builds the live camera preview widget.
  Widget buildPreview();

  /// Releases camera hardware resources.
  Future<void> dispose();
}

/// Abstracts device camera discovery and opening.
abstract interface class CameraService {
  /// Returns available camera lens directions on this device.
  Future<List<CameraLens>> getAvailableLenses();

  /// Opens a camera session for the requested [lens].
  Future<CameraSession> openCamera(CameraLens lens);
}

/// [CameraSession] backed by the `camera` plugin's [CameraController].
class DeviceCameraSession implements CameraSession {
  DeviceCameraSession({required this.lens, required this.controller});

  @override
  final CameraLens lens;

  final CameraController controller;
  bool _isDisposing = false;

  @override
  double get aspectRatio {
    if (_isDisposing || !controller.value.isInitialized) {
      return 1.0;
    }
    return controller.value.aspectRatio;
  }

  @override
  Widget buildPreview() {
    if (_isDisposing || !controller.value.isInitialized) {
      return const ColoredBox(color: Colors.black);
    }
    return CameraPreview(
      controller,
      key: ValueKey('${lens.name}-${controller.cameraId}'),
    );
  }

  @override
  Future<void> dispose() async {
    if (_isDisposing) return;
    _isDisposing = true;
    // Allow any mounted CameraPreview widget to unmount before disposing.
    await Future<void>.delayed(const Duration(milliseconds: 32));
    await controller.dispose();
  }
}

/// [CameraService] backed by the `camera` plugin.
class DeviceCameraService implements CameraService {
  List<CameraDescription>? _cachedCameras;

  Future<List<CameraDescription>> _getCameras() async {
    return _cachedCameras ??= await availableCameras();
  }

  @override
  Future<List<CameraLens>> getAvailableLenses() async {
    final cameras = await _getCameras();
    final lenses = <CameraLens>[];

    for (final camera in cameras) {
      final lens = _toCameraLens(camera.lensDirection);
      if (lens != null && !lenses.contains(lens)) {
        lenses.add(lens);
      }
    }

    return lenses;
  }

  @override
  Future<CameraSession> openCamera(CameraLens lens) async {
    final cameras = await _getCameras();
    if (cameras.isEmpty) {
      throw StateError('No cameras are available on this device.');
    }

    final targetDirection = switch (lens) {
      CameraLens.front => CameraLensDirection.front,
      CameraLens.back => CameraLensDirection.back,
    };

    final description = cameras.firstWhere(
      (camera) => camera.lensDirection == targetDirection,
      orElse: () => cameras.first,
    );
    final resolvedLens = _toCameraLens(description.lensDirection) ?? lens;

    final controller = CameraController(
      description,
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await controller.initialize();
    } catch (_) {
      await controller.dispose();
      rethrow;
    }

    return DeviceCameraSession(lens: resolvedLens, controller: controller);
  }

  CameraLens? _toCameraLens(CameraLensDirection direction) {
    return switch (direction) {
      CameraLensDirection.front => CameraLens.front,
      CameraLensDirection.back => CameraLens.back,
      CameraLensDirection.external => null,
    };
  }
}
