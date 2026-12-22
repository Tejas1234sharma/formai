import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/camera_lens.dart';

/// Active camera preview session wrapper so callers and tests stay decoupled
/// from concrete [CameraController] instances.
abstract interface class CameraSession {
  CameraLens get lens;

  /// Width-to-height aspect ratio reported by the camera sensor in landscape.
  double get aspectRatio;

  /// Sensor orientation in clockwise degrees (typically 90 or 270 on mobile).
  int get sensorOrientation;

  /// Current device orientation reported by the camera controller.
  DeviceOrientation get deviceOrientation;

  /// Builds the live camera preview widget.
  Widget buildPreview();

  /// Starts streaming raw camera frames to [onFrame].
  Future<void> startImageStream(void Function(CameraImage image) onFrame);

  /// Stops the active image stream, if running.
  Future<void> stopImageStream();

  /// Locks the camera capture & preview orientation so it stays aligned with
  /// the screen orientation even when system auto-rotate is disabled.
  Future<void> lockOrientation(DeviceOrientation orientation);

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
  bool _isStreaming = false;

  @override
  double get aspectRatio {
    if (_isDisposing || !controller.value.isInitialized) {
      return 1.0;
    }
    return controller.value.aspectRatio;
  }

  @override
  int get sensorOrientation => controller.description.sensorOrientation;

  @override
  DeviceOrientation get deviceOrientation {
    if (_isDisposing || !controller.value.isInitialized) {
      return DeviceOrientation.portraitUp;
    }
    return controller.value.lockedCaptureOrientation ??
        controller.value.deviceOrientation;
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
  Future<void> startImageStream(void Function(CameraImage image) onFrame) async {
    if (_isDisposing || !controller.value.isInitialized || _isStreaming) {
      return;
    }
    _isStreaming = true;
    try {
      await controller.startImageStream(onFrame);
    } catch (_) {
      _isStreaming = false;
      rethrow;
    }
  }

  @override
  Future<void> stopImageStream() async {
    if (!_isStreaming) return;
    _isStreaming = false;
    if (!controller.value.isInitialized) return;
    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
    } on CameraException {
      // Ignore stop errors if the camera is already tearing down.
    }
  }

  @override
  Future<void> lockOrientation(DeviceOrientation orientation) async {
    if (_isDisposing || !controller.value.isInitialized) return;
    try {
      await controller.lockCaptureOrientation(orientation);
    } on CameraException {
      // Ignore transient errors if camera is switching or tearing down.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposing) return;
    _isDisposing = true;
    await stopImageStream();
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

    // NV21 on Android (ML Kit / CameraX) and BGRA8888 on iOS.
    final imageFormatGroup = defaultTargetPlatform == TargetPlatform.iOS
        ? ImageFormatGroup.bgra8888
        : ImageFormatGroup.nv21;

    final controller = CameraController(
      description,
      // Keep medium (720x480 on Android CameraX) for accurate distant joints;
      // FPS stayed ~14 on device at low so lower res only hurt confidence.
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: imageFormatGroup,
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
