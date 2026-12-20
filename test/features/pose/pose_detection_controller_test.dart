import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/data/datasources/pose_detector_service.dart';
import 'package:form_ai/features/pose/domain/entities/camera_lens.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/pose/presentation/providers/pose_detection_controller.dart';

import 'camera_preview_controller_test.dart';

class FakePoseDetectorService implements PoseDetectorService {
  FakePoseDetectorService({this.delay, this.completer});

  final Duration? delay;
  Completer<void>? completer;
  int detectCalls = 0;
  bool isDisposed = false;

  @override
  Future<PoseDetectionResult?> detectPose(
    CameraImage frame, {
    required CameraLens lens,
    required int sensorOrientation,
    required DeviceOrientation deviceOrientation,
  }) async {
    detectCalls++;
    if (completer != null) {
      await completer!.future;
    } else if (delay != null) {
      await Future<void>.delayed(delay!);
    }
    return PoseDetectionResult(
      landmarks: const {
        PoseJoint.nose: PoseLandmarkPoint(
          joint: PoseJoint.nose,
          x: 240,
          y: 160,
          z: 0,
          likelihood: 0.95,
        ),
      },
      imageWidth: frame.width.toDouble(),
      imageHeight: frame.height.toDouble(),
      rotationDegrees: 90,
      isMirrored: lens == CameraLens.front,
      swapDimensionsForRotation: true,
    );
  }

  @override
  Future<void> dispose() async {
    isDisposed = true;
  }
}

CameraImage _buildFakeFrame() {
  // ignore: deprecated_member_use
  return CameraImage.fromPlatformData({
    'format': 17,
    'width': 640,
    'height': 480,
    'planes': [
      {'bytes': Uint8List(4), 'bytesPerRow': 640, 'bytesPerPixel': 1},
    ],
  });
}

Future<void> _flush() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('PoseDetectionController', () {
    test(
      'attaches session, emits pose & fps, and skips frames while busy',
      () async {
        final gate = Completer<void>();
        final detector = FakePoseDetectorService(completer: gate);
        final session = FakeCameraSession(lens: CameraLens.front);
        final container = ProviderContainer(
          overrides: [poseDetectorServiceProvider.overrideWithValue(detector)],
        );
        addTearDown(container.dispose);

        container.listen(poseDetectionControllerProvider, (_, _) {});
        final controller = container.read(
          poseDetectionControllerProvider.notifier,
        );

        await controller.attachSession(session);
        expect(session.isStreaming, isTrue);

        // Emit three frames while the first is still running.
        session.emitFrame(_buildFakeFrame());
        session.emitFrame(_buildFakeFrame());
        session.emitFrame(_buildFakeFrame());
        await _flush();

        expect(detector.detectCalls, 1);

        gate.complete();
        await _flush();

        final state = container.read(poseDetectionControllerProvider);
        expect(state.pose, isNotNull);
        expect(state.pose!.landmarks, contains(PoseJoint.nose));
        expect(state.fps, greaterThanOrEqualTo(1));
      },
    );

    test('throttles rapid sequential frames inside minimum interval', () async {
      final detector = FakePoseDetectorService();
      final session = FakeCameraSession(lens: CameraLens.back);
      final container = ProviderContainer(
        overrides: [poseDetectorServiceProvider.overrideWithValue(detector)],
      );
      addTearDown(container.dispose);

      container.listen(poseDetectionControllerProvider, (_, _) {});
      final controller = container.read(
        poseDetectionControllerProvider.notifier,
      );

      await controller.attachSession(session);
      session.emitFrame(_buildFakeFrame());
      await _flush();

      // Immediate next frame should be skipped due to throttle interval.
      session.emitFrame(_buildFakeFrame());
      await _flush();
      expect(detector.detectCalls, 1);

      // After waiting beyond kMinPoseFrameInterval, next frame runs.
      await Future<void>.delayed(
        kMinPoseFrameInterval + const Duration(milliseconds: 10),
      );
      session.emitFrame(_buildFakeFrame());
      await _flush();
      expect(detector.detectCalls, 2);
    });

    test('detachSession stops streaming and clears stale pose', () async {
      final detector = FakePoseDetectorService();
      final session = FakeCameraSession(lens: CameraLens.front);
      final container = ProviderContainer(
        overrides: [poseDetectorServiceProvider.overrideWithValue(detector)],
      );
      addTearDown(container.dispose);

      container.listen(poseDetectionControllerProvider, (_, _) {});
      final controller = container.read(
        poseDetectionControllerProvider.notifier,
      );

      await controller.attachSession(session);
      session.emitFrame(_buildFakeFrame());
      await _flush();
      expect(container.read(poseDetectionControllerProvider).pose, isNotNull);

      await controller.detachSession();
      expect(session.isStreaming, isFalse);
      expect(container.read(poseDetectionControllerProvider).pose, isNull);
      expect(container.read(poseDetectionControllerProvider).fps, 0);
    });

    test('stops stream and disposes detector on container dispose', () async {
      final detector = FakePoseDetectorService();
      final session = FakeCameraSession(lens: CameraLens.front);
      final container = ProviderContainer(
        overrides: [poseDetectorServiceProvider.overrideWithValue(detector)],
      );

      container.listen(poseDetectionControllerProvider, (_, _) {});
      final controller = container.read(
        poseDetectionControllerProvider.notifier,
      );

      await controller.attachSession(session);
      container.dispose();
      await _flush();

      expect(session.isStreaming, isFalse);
      expect(detector.isDisposed, isTrue);
    });
  });
}
