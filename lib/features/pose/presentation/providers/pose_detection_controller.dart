import 'dart:async';
import 'dart:collection';

import 'package:camera/camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/camera_service.dart';
import '../../data/datasources/pose_detector_service.dart';
import 'pose_detection_state.dart';

part 'pose_detection_controller.g.dart';

/// Target detection cadence (~18 FPS, inside the plan's 15–20 FPS range).
const int kTargetPoseFps = 18;
const Duration kMinPoseFrameInterval = Duration(milliseconds: 55);

/// Provides the injectable [PoseDetectorService] instance and disposes it
/// automatically when the pose screen is torn down.
@riverpod
PoseDetectorService poseDetectorService(Ref ref) {
  return MlKitPoseDetectorService();
}

/// Manages camera frame streaming, throttling, ML Kit inference, and FPS
/// reporting for the `/pose` preview screen.
@riverpod
class PoseDetectionController extends _$PoseDetectionController {
  CameraSession? _attachedSession;
  bool _isProcessingFrame = false;
  DateTime? _lastFrameStartedAt;
  final Queue<DateTime> _detectionTimestamps = Queue<DateTime>();
  int _sessionGeneration = 0;

  @override
  PoseOverlayState build() {
    _attachedSession = null;
    _isProcessingFrame = false;
    _lastFrameStartedAt = null;
    _detectionTimestamps.clear();
    _sessionGeneration = 0;

    // Tie detector lifetime directly to this controller so it initializes on
    // entry and disposes cleanly when leaving /pose.
    final detector = ref.watch(poseDetectorServiceProvider);
    ref.onDispose(() {
      _sessionGeneration++;
      final session = _attachedSession;
      _attachedSession = null;
      if (session != null) {
        unawaited(session.stopImageStream());
      }
      unawaited(detector.dispose());
    });

    return const PoseOverlayState(targetFps: kTargetPoseFps);
  }

  /// Starts streaming frames from [session] into the pose detector.
  Future<void> attachSession(CameraSession session) async {
    if (identical(_attachedSession, session)) return;

    await detachSession();
    if (!ref.mounted) return;

    final generation = ++_sessionGeneration;
    _attachedSession = session;
    _lastFrameStartedAt = null;
    _detectionTimestamps.clear();

    state = const PoseOverlayState(targetFps: kTargetPoseFps, isActive: true);

    try {
      await session.startImageStream(
        (frame) => unawaited(_handleFrame(frame, session, generation)),
      );
    } catch (_) {
      if (ref.mounted && _sessionGeneration == generation) {
        _attachedSession = null;
        state = const PoseOverlayState(targetFps: kTargetPoseFps);
      }
    }
  }

  /// Stops streaming from the current camera session and clears stale poses.
  Future<void> detachSession() async {
    _sessionGeneration++;
    final previous = _attachedSession;
    _attachedSession = null;
    _isProcessingFrame = false;
    _lastFrameStartedAt = null;
    _detectionTimestamps.clear();

    if (ref.mounted) {
      state = const PoseOverlayState(targetFps: kTargetPoseFps);
    }

    if (previous != null) {
      await previous.stopImageStream();
    }
  }

  /// Processes a single incoming frame if not busy and throttle interval elapsed.
  Future<void> _handleFrame(
    CameraImage frame,
    CameraSession session,
    int generation,
  ) async {
    if (!ref.mounted || _sessionGeneration != generation) return;
    if (_isProcessingFrame) return;

    final now = DateTime.now();
    final lastStarted = _lastFrameStartedAt;
    if (lastStarted != null &&
        now.difference(lastStarted) < kMinPoseFrameInterval) {
      return;
    }

    _isProcessingFrame = true;
    _lastFrameStartedAt = now;

    try {
      final result = await ref
          .read(poseDetectorServiceProvider)
          .detectPose(
            frame,
            lens: session.lens,
            sensorOrientation: session.sensorOrientation,
            deviceOrientation: session.deviceOrientation,
          );

      if (!ref.mounted || _sessionGeneration != generation) return;

      final completedAt = DateTime.now();
      final fps = _recordDetectionAndComputeFps(completedAt);

      state = state.copyWith(
        pose: result ?? state.pose,
        fps: fps,
        isActive: true,
      );
    } finally {
      if (_sessionGeneration == generation) {
        _isProcessingFrame = false;
      }
    }
  }

  double _recordDetectionAndComputeFps(DateTime timestamp) {
    final cutoff = timestamp.subtract(const Duration(seconds: 1));
    _detectionTimestamps.addLast(timestamp);
    while (_detectionTimestamps.isNotEmpty &&
        _detectionTimestamps.first.isBefore(cutoff)) {
      _detectionTimestamps.removeFirst();
    }
    return _detectionTimestamps.length.toDouble();
  }
}
