import 'dart:async';
import 'dart:collection';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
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
  Duration _lastProcessingDuration = Duration.zero;
  final Queue<DateTime> _detectionTimestamps = Queue<DateTime>();
  final Stopwatch _frameStopwatch = Stopwatch();
  DateTime? _lastPerfLogAt;
  int _perfProcessedCount = 0;
  int _perfDroppedCount = 0;
  int _perfTotalMs = 0;
  int _perfMaxMs = 0;
  int _sessionGeneration = 0;

  @override
  PoseOverlayState build() {
    _attachedSession = null;
    _isProcessingFrame = false;
    _lastFrameStartedAt = null;
    _lastProcessingDuration = Duration.zero;
    _detectionTimestamps.clear();
    _resetPerfWindow();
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
    _lastProcessingDuration = Duration.zero;
    _detectionTimestamps.clear();
    _resetPerfWindow();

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
    _lastProcessingDuration = Duration.zero;
    _detectionTimestamps.clear();
    _resetPerfWindow();

    if (ref.mounted) {
      state = const PoseOverlayState(targetFps: kTargetPoseFps);
    }

    if (previous != null) {
      await previous.stopImageStream();
    }
  }

  /// Processes a single incoming frame if not busy and the adaptive throttle
  /// interval has elapsed (always dropping stale/overlapping frames).
  Future<void> _handleFrame(
    CameraImage frame,
    CameraSession session,
    int generation,
  ) async {
    if (!ref.mounted || _sessionGeneration != generation) return;
    if (_isProcessingFrame) {
      _perfDroppedCount++;
      return;
    }

    final now = DateTime.now();
    final lastStarted = _lastFrameStartedAt;
    final adaptiveInterval = _lastProcessingDuration > kMinPoseFrameInterval
        ? _lastProcessingDuration
        : kMinPoseFrameInterval;
    if (lastStarted != null && now.difference(lastStarted) < adaptiveInterval) {
      _perfDroppedCount++;
      return;
    }

    _isProcessingFrame = true;
    _lastFrameStartedAt = now;
    _frameStopwatch
      ..reset()
      ..start();

    try {
      final result = await ref
          .read(poseDetectorServiceProvider)
          .detectPose(
            frame,
            lens: session.lens,
            sensorOrientation: session.sensorOrientation,
            deviceOrientation: session.deviceOrientation,
          );

      _frameStopwatch.stop();
      final elapsed = _frameStopwatch.elapsed;
      _lastProcessingDuration = elapsed;

      if (!ref.mounted || _sessionGeneration != generation) return;

      final completedAt = DateTime.now();
      final fps = _recordDetectionAndComputeFps(completedAt);
      _recordPerfSample(
        elapsedMs: elapsed.inMilliseconds,
        fps: fps,
        frameWidth: frame.width,
        frameHeight: frame.height,
        now: completedAt,
      );

      state = state.copyWith(
        pose: result ?? state.pose,
        fps: fps,
        isActive: true,
      );
    } finally {
      _frameStopwatch.stop();
      if (_sessionGeneration == generation) {
        _isProcessingFrame = false;
      }
    }
  }

  void _recordPerfSample({
    required int elapsedMs,
    required double fps,
    required int frameWidth,
    required int frameHeight,
    required DateTime now,
  }) {
    _perfProcessedCount++;
    _perfTotalMs += elapsedMs;
    if (elapsedMs > _perfMaxMs) {
      _perfMaxMs = elapsedMs;
    }

    final lastLog = _lastPerfLogAt;
    if (lastLog == null) {
      _lastPerfLogAt = now;
      return;
    }
    if (now.difference(lastLog) >= const Duration(seconds: 2)) {
      final avgMs = _perfProcessedCount == 0
          ? 0.0
          : _perfTotalMs / _perfProcessedCount;
      if (kDebugMode) {
        debugPrint(
          '[PosePerf] fps=${fps.toStringAsFixed(1)} '
          'avgMs=${avgMs.toStringAsFixed(1)} maxMs=$_perfMaxMs '
          'dropped=$_perfDroppedCount frame=${frameWidth}x$frameHeight',
        );
      }
      _perfProcessedCount = 0;
      _perfDroppedCount = 0;
      _perfTotalMs = 0;
      _perfMaxMs = 0;
      _lastPerfLogAt = now;
    }
  }

  void _resetPerfWindow() {
    _lastPerfLogAt = null;
    _perfProcessedCount = 0;
    _perfDroppedCount = 0;
    _perfTotalMs = 0;
    _perfMaxMs = 0;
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
