import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../domain/entities/camera_lens.dart';
import '../../domain/entities/pose_detection_result.dart';
import '../../domain/entities/pose_joint.dart';
import '../../domain/entities/pose_landmark_point.dart';

/// Abstracts on-device pose detection from camera stream frames.
abstract interface class PoseDetectorService {
  /// Runs pose detection on a single [frame].
  ///
  /// Returns `null` when the frame format is unsupported or the detector is
  /// already closed.
  Future<PoseDetectionResult?> detectPose(
    CameraImage frame, {
    required CameraLens lens,
    required int sensorOrientation,
    required DeviceOrientation deviceOrientation,
  });

  /// Closes underlying native detector resources.
  Future<void> dispose();
}

/// [PoseDetectorService] backed by `google_mlkit_pose_detection`.
class MlKitPoseDetectorService implements PoseDetectorService {
  MlKitPoseDetectorService({PoseDetector? detector})
    : _detector =
          detector ??
          PoseDetector(
            options: PoseDetectorOptions(
              model: PoseDetectionModel.base,
              mode: PoseDetectionMode.stream,
            ),
          );

  final PoseDetector _detector;
  bool _isClosed = false;

  @override
  Future<PoseDetectionResult?> detectPose(
    CameraImage frame, {
    required CameraLens lens,
    required int sensorOrientation,
    required DeviceOrientation deviceOrientation,
  }) async {
    if (_isClosed) return null;

    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    final rotation = _computeRotation(
      isAndroid: isAndroid,
      lens: lens,
      sensorOrientation: sensorOrientation,
      deviceOrientation: deviceOrientation,
    );
    if (rotation == null) return null;

    final inputImage = _buildInputImage(
      frame: frame,
      rotation: rotation,
      isAndroid: isAndroid,
    );
    if (inputImage == null) return null;

    try {
      final poses = await _detector.processImage(inputImage);
      if (_isClosed || poses.isEmpty) {
        return PoseDetectionResult(
          landmarks: const {},
          imageWidth: frame.width.toDouble(),
          imageHeight: frame.height.toDouble(),
          rotationDegrees: rotation.rawValue,
          isMirrored: lens == CameraLens.front,
          swapDimensionsForRotation: isAndroid,
        );
      }

      final landmarks = <PoseJoint, PoseLandmarkPoint>{};
      for (final entry in poses.first.landmarks.entries) {
        final joint = _mapJoint(entry.key);
        final point = entry.value;
        landmarks[joint] = PoseLandmarkPoint(
          joint: joint,
          x: point.x,
          y: point.y,
          z: point.z,
          likelihood: point.likelihood,
        );
      }

      return PoseDetectionResult(
        landmarks: landmarks,
        imageWidth: frame.width.toDouble(),
        imageHeight: frame.height.toDouble(),
        rotationDegrees: rotation.rawValue,
        isMirrored: lens == CameraLens.front,
        swapDimensionsForRotation: isAndroid,
      );
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> dispose() async {
    if (_isClosed) return;
    _isClosed = true;
    await _detector.close();
  }

  InputImageRotation? _computeRotation({
    required bool isAndroid,
    required CameraLens lens,
    required int sensorOrientation,
    required DeviceOrientation deviceOrientation,
  }) {
    if (!isAndroid) {
      return InputImageRotationValue.fromRawValue(sensorOrientation);
    }

    final rotationCompensation = switch (deviceOrientation) {
      DeviceOrientation.portraitUp => 0,
      DeviceOrientation.landscapeLeft => 90,
      DeviceOrientation.portraitDown => 180,
      DeviceOrientation.landscapeRight => 270,
    };

    final compensated = lens == CameraLens.front
        ? (sensorOrientation + rotationCompensation) % 360
        : (sensorOrientation - rotationCompensation + 360) % 360;

    return InputImageRotationValue.fromRawValue(compensated);
  }

  InputImage? _buildInputImage({
    required CameraImage frame,
    required InputImageRotation rotation,
    required bool isAndroid,
  }) {
    if (frame.planes.length != 1) return null;

    // On CameraX Android initialized with ImageFormatGroup.nv21, streamed
    // frames still report raw format yuv420 even though plane 0 holds NV21.
    final format = isAndroid
        ? InputImageFormat.nv21
        : InputImageFormatValue.fromRawValue(frame.format.raw as int);
    if (format == null) return null;

    final plane = frame.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(frame.width.toDouble(), frame.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  PoseJoint _mapJoint(PoseLandmarkType type) {
    return switch (type) {
      PoseLandmarkType.nose => PoseJoint.nose,
      PoseLandmarkType.leftEyeInner => PoseJoint.leftEyeInner,
      PoseLandmarkType.leftEye => PoseJoint.leftEye,
      PoseLandmarkType.leftEyeOuter => PoseJoint.leftEyeOuter,
      PoseLandmarkType.rightEyeInner => PoseJoint.rightEyeInner,
      PoseLandmarkType.rightEye => PoseJoint.rightEye,
      PoseLandmarkType.rightEyeOuter => PoseJoint.rightEyeOuter,
      PoseLandmarkType.leftEar => PoseJoint.leftEar,
      PoseLandmarkType.rightEar => PoseJoint.rightEar,
      PoseLandmarkType.leftMouth => PoseJoint.leftMouth,
      PoseLandmarkType.rightMouth => PoseJoint.rightMouth,
      PoseLandmarkType.leftShoulder => PoseJoint.leftShoulder,
      PoseLandmarkType.rightShoulder => PoseJoint.rightShoulder,
      PoseLandmarkType.leftElbow => PoseJoint.leftElbow,
      PoseLandmarkType.rightElbow => PoseJoint.rightElbow,
      PoseLandmarkType.leftWrist => PoseJoint.leftWrist,
      PoseLandmarkType.rightWrist => PoseJoint.rightWrist,
      PoseLandmarkType.leftPinky => PoseJoint.leftPinky,
      PoseLandmarkType.rightPinky => PoseJoint.rightPinky,
      PoseLandmarkType.leftIndex => PoseJoint.leftIndex,
      PoseLandmarkType.rightIndex => PoseJoint.rightIndex,
      PoseLandmarkType.leftThumb => PoseJoint.leftThumb,
      PoseLandmarkType.rightThumb => PoseJoint.rightThumb,
      PoseLandmarkType.leftHip => PoseJoint.leftHip,
      PoseLandmarkType.rightHip => PoseJoint.rightHip,
      PoseLandmarkType.leftKnee => PoseJoint.leftKnee,
      PoseLandmarkType.rightKnee => PoseJoint.rightKnee,
      PoseLandmarkType.leftAnkle => PoseJoint.leftAnkle,
      PoseLandmarkType.rightAnkle => PoseJoint.rightAnkle,
      PoseLandmarkType.leftHeel => PoseJoint.leftHeel,
      PoseLandmarkType.rightHeel => PoseJoint.rightHeel,
      PoseLandmarkType.leftFootIndex => PoseJoint.leftFootIndex,
      PoseLandmarkType.rightFootIndex => PoseJoint.rightFootIndex,
    };
  }
}
