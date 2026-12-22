import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/push_up_state.dart';

/// Result of selecting the better-visible arm for push-up elbow tracking.
class SelectedArmResult {
  const SelectedArmResult({
    required this.angle,
    required this.side,
    required this.leftElbowAngle,
    required this.rightElbowAngle,
  });

  /// Winning arm elbow angle, or `null` if neither arm meets confidence.
  final double? angle;

  /// `'L'`, `'R'`, or `null` when neither side meets confidence.
  final String? side;

  /// Raw left elbow angle (even if low confidence, for debug display).
  final double? leftElbowAngle;

  /// Raw right elbow angle (even if low confidence, for debug display).
  final double? rightElbowAngle;
}

/// Pure-Dart state machine that counts complete push-up repetitions from elbow
/// angles using hysteresis, configurable per-transition debouncing, and
/// confidence gating.
///
/// Thresholds follow `docs/PLAN.md`:
/// - Top / arms extended: elbow angle `>= 160°`
/// - Bottom (full depth): elbow angle `< 90°`
///
/// Deadbands (`descendingThreshold = 145°`, `ascendingThreshold = 105°`) and
/// [confirmationFrames] prevent threshold jitter from oscillating states or
/// double-counting reps. [bottomConfirmationFrames] defaults to
/// [confirmationFrames] and can be lowered (e.g. `1`) so low-FPS streams
/// (~8–14 FPS) do not miss brief bottom positions.
class PushUpRepCounter {
  PushUpRepCounter({
    this.upThreshold = 160.0,
    this.descendingThreshold = 145.0,
    this.bottomThreshold = 90.0,
    this.ascendingThreshold = 105.0,
    this.confirmationFrames = 2,
    int? bottomConfirmationFrames,
    this.minRepDuration = Duration.zero,
    this.onAttemptComplete,
  }) : bottomConfirmationFrames = bottomConfirmationFrames ?? confirmationFrames,
       assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         (bottomConfirmationFrames ?? confirmationFrames) >= 1,
         'bottomConfirmationFrames must be >= 1',
       ),
       assert(
         bottomThreshold < ascendingThreshold &&
             ascendingThreshold < descendingThreshold &&
             descendingThreshold < upThreshold,
         'Thresholds must satisfy bottom < ascending < descending < up',
       );

  final double upThreshold;
  final double descendingThreshold;
  final double bottomThreshold;
  final double ascendingThreshold;
  final int confirmationFrames;
  final int bottomConfirmationFrames;
  final Duration minRepDuration;

  /// Invoked when a rep attempt finishes (counted, halfRep, tooFast, cancelled).
  final void Function(PushUpAttemptLog log)? onAttemptComplete;

  int _repCount = 0;
  int _attemptNumber = 0;
  PushUpPhase _phase = PushUpPhase.up;
  PushUpFeedback _feedback = PushUpFeedback.ready;
  bool _isTracking = false;
  double? _lastAngle;
  DateTime? _repStartedAt;
  double? _attemptMinElbow;
  double? _attemptMaxElbow;
  double? _prevStandingAngle;
  PushUpDebugMetrics? _lastDebugMetrics;

  // Debounce tracker for the next candidate phase transition.
  PushUpPhase? _pendingPhase;
  int _pendingCount = 0;

  /// Current immutable state snapshot.
  PushUpSnapshot get snapshot => PushUpSnapshot(
    repCount: _repCount,
    phase: _phase,
    feedback: _feedback,
    isTracking: _isTracking,
    elbowAngle: _lastAngle,
    debugMetrics: _lastDebugMetrics,
  );

  /// Current attempt's minimum elbow angle observed so far.
  double? get attemptMinElbow => _attemptMinElbow;

  /// Current attempt's maximum elbow angle observed so far.
  double? get attemptMaxElbow => _attemptMaxElbow;

  /// Selects the better-visible arm (higher average confidence across
  /// shoulder, elbow, and wrist) when all three joints meet [minConfidence].
  static SelectedArmResult selectBestArm(
    PoseDetectionResult pose, {
    double minConfidence = 0.55,
  }) {
    final leftRaw = JointAngleCalculator.elbowAngle(
      pose,
      side: BodySide.left,
      minConfidence: 0.0,
    );
    final rightRaw = JointAngleCalculator.elbowAngle(
      pose,
      side: BodySide.right,
      minConfidence: 0.0,
    );

    final leftValid = _validArmConfidence(
      pose,
      shoulder: PoseJoint.leftShoulder,
      elbow: PoseJoint.leftElbow,
      wrist: PoseJoint.leftWrist,
      minConfidence: minConfidence,
    );
    final rightValid = _validArmConfidence(
      pose,
      shoulder: PoseJoint.rightShoulder,
      elbow: PoseJoint.rightElbow,
      wrist: PoseJoint.rightWrist,
      minConfidence: minConfidence,
    );

    if (leftValid == null && rightValid == null) {
      return SelectedArmResult(
        angle: null,
        side: null,
        leftElbowAngle: leftRaw,
        rightElbowAngle: rightRaw,
      );
    }
    if (rightValid == null || (leftValid != null && leftValid >= rightValid)) {
      return SelectedArmResult(
        angle: leftRaw,
        side: leftRaw == null ? null : 'L',
        leftElbowAngle: leftRaw,
        rightElbowAngle: rightRaw,
      );
    }
    return SelectedArmResult(
      angle: rightRaw,
      side: rightRaw == null ? null : 'R',
      leftElbowAngle: leftRaw,
      rightElbowAngle: rightRaw,
    );
  }

  /// Extracts the elbow angle from [pose], averaging left and right arms when
  /// both are available and falling back to whichever side is visible.
  static double? extractElbowAngle(
    PoseDetectionResult pose, {
    double minConfidence = JointAngleCalculator.defaultMinConfidence,
  }) {
    final left = JointAngleCalculator.elbowAngle(
      pose,
      side: BodySide.left,
      minConfidence: minConfidence,
    );
    final right = JointAngleCalculator.elbowAngle(
      pose,
      side: BodySide.right,
      minConfidence: minConfidence,
    );

    if (left != null && right != null) {
      return (left + right) / 2.0;
    }
    return left ?? right;
  }

  /// Processes a single elbow angle measurement in degrees.
  ///
  /// - Passing [isInPosition] as `false` cancels any in-progress rep cycle
  ///   while preserving [repCount].
  /// - Passing [lowConfidence] as `true` pauses counting without losing
  ///   [repCount] or [phase] and shows `"Move closer / side view"`.
  /// - Passing `null` (or a non-finite value) marks tracking inactive without
  ///   losing the current rep count or active phase.
  PushUpSnapshot update(
    double? elbowAngle, {
    bool isInPosition = true,
    bool lowConfidence = false,
    DateTime? timestamp,
    PushUpDebugMetrics? debugMetrics,
  }) {
    if (debugMetrics != null) {
      _lastDebugMetrics = debugMetrics;
    }

    final now = timestamp ?? DateTime.now();

    if (!isInPosition) {
      if (_phase != PushUpPhase.up) {
        _emitAttempt(counted: false, reason: 'cancelled', now: now);
      }
      _isTracking = false;
      _phase = PushUpPhase.up;
      _feedback = PushUpFeedback.notInPosition;
      _resetAttemptTracking();
      _lastAngle = null;
      _clearPendingTransition();
      return snapshot;
    }

    if (lowConfidence) {
      _isTracking = false;
      _feedback = PushUpFeedback.lowConfidence;
      _clearPendingTransition();
      return snapshot;
    }

    if (elbowAngle == null || !elbowAngle.isFinite) {
      _isTracking = false;
      _feedback = PushUpFeedback.noPerson;
      _clearPendingTransition();
      return snapshot;
    }

    _isTracking = true;
    _lastAngle = elbowAngle;

    switch (_phase) {
      case PushUpPhase.up:
        if (elbowAngle <= descendingThreshold) {
          if (_confirmTransition(PushUpPhase.descending)) {
            _phase = PushUpPhase.descending;
            _repStartedAt = now;
            final startMax = _prevStandingAngle == null
                ? elbowAngle
                : math.max(_prevStandingAngle!, elbowAngle);
            _attemptMinElbow = elbowAngle;
            _attemptMaxElbow = startMax;
            _feedback = PushUpFeedback.goLower;
          }
        } else {
          _prevStandingAngle = elbowAngle;
          _clearPendingTransition();
          if (_feedback == PushUpFeedback.noPerson ||
              _feedback == PushUpFeedback.notInPosition ||
              _feedback == PushUpFeedback.lowConfidence) {
            _feedback = PushUpFeedback.ready;
          }
        }

      case PushUpPhase.descending:
        _recordAttemptAngle(elbowAngle);
        if (elbowAngle < bottomThreshold) {
          if (_confirmTransition(
            PushUpPhase.bottom,
            requiredFrames: bottomConfirmationFrames,
          )) {
            _phase = PushUpPhase.bottom;
            _feedback = PushUpFeedback.goodDepth;
          }
        } else if (elbowAngle >= upThreshold) {
          // Returned to top without reaching full depth: no rep counted.
          if (_confirmTransition(PushUpPhase.up)) {
            _emitAttempt(counted: false, reason: 'halfRep', now: now);
            _phase = PushUpPhase.up;
            _resetAttemptTracking();
            _prevStandingAngle = elbowAngle;
            _feedback = PushUpFeedback.goLower;
          }
        } else {
          _clearPendingTransition();
          _feedback = PushUpFeedback.goLower;
        }

      case PushUpPhase.bottom:
        _recordAttemptAngle(elbowAngle);
        if (elbowAngle >= ascendingThreshold) {
          if (_confirmTransition(PushUpPhase.ascending)) {
            _phase = PushUpPhase.ascending;
            _feedback = PushUpFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = PushUpFeedback.goodDepth;
        }

      case PushUpPhase.ascending:
        _recordAttemptAngle(elbowAngle);
        if (elbowAngle >= upThreshold) {
          if (_confirmTransition(PushUpPhase.up)) {
            _phase = PushUpPhase.up;
            final startedAt = _repStartedAt;
            final elapsedOk =
                minRepDuration == Duration.zero ||
                startedAt == null ||
                now.difference(startedAt) >= minRepDuration;
            if (elapsedOk) {
              _repCount++;
              _emitAttempt(counted: true, reason: 'counted', now: now);
              _feedback = PushUpFeedback.repCounted;
            } else {
              _emitAttempt(counted: false, reason: 'tooFast', now: now);
              _feedback = PushUpFeedback.ready;
            }
            _resetAttemptTracking();
            _prevStandingAngle = elbowAngle;
          }
        } else if (elbowAngle < bottomThreshold) {
          // Dropped back to bottom before finishing the rep.
          if (_confirmTransition(
            PushUpPhase.bottom,
            requiredFrames: bottomConfirmationFrames,
          )) {
            _phase = PushUpPhase.bottom;
            _feedback = PushUpFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = PushUpFeedback.goodDepth;
        }
    }

    return snapshot;
  }

  /// Resets rep count, phase, feedback, and debounce state.
  void reset() {
    _repCount = 0;
    _attemptNumber = 0;
    _phase = PushUpPhase.up;
    _feedback = PushUpFeedback.ready;
    _isTracking = false;
    _lastAngle = null;
    _prevStandingAngle = null;
    _lastDebugMetrics = null;
    _resetAttemptTracking();
    _clearPendingTransition();
  }

  void _recordAttemptAngle(double angle) {
    _attemptMinElbow = _attemptMinElbow == null
        ? angle
        : math.min(_attemptMinElbow!, angle);
    _attemptMaxElbow = _attemptMaxElbow == null
        ? angle
        : math.max(_attemptMaxElbow!, angle);
  }

  void _emitAttempt({
    required bool counted,
    required String reason,
    required DateTime now,
  }) {
    final callback = onAttemptComplete;
    if (callback == null) return;

    _attemptNumber++;
    final startedAt = _repStartedAt;
    final duration = startedAt != null && now.isAfter(startedAt)
        ? now.difference(startedAt)
        : Duration.zero;

    callback(
      PushUpAttemptLog(
        attemptNumber: _attemptNumber,
        counted: counted,
        reason: reason,
        minElbowAngle: _attemptMinElbow,
        maxElbowAngle: _attemptMaxElbow,
        duration: duration,
      ),
    );
  }

  void _resetAttemptTracking() {
    _repStartedAt = null;
    _attemptMinElbow = null;
    _attemptMaxElbow = null;
  }

  bool _confirmTransition(PushUpPhase target, {int? requiredFrames}) {
    final needed = requiredFrames ?? confirmationFrames;
    if (_pendingPhase == target) {
      _pendingCount++;
    } else {
      _pendingPhase = target;
      _pendingCount = 1;
    }

    if (_pendingCount >= needed) {
      _clearPendingTransition();
      return true;
    }
    return false;
  }

  void _clearPendingTransition() {
    _pendingPhase = null;
    _pendingCount = 0;
  }

  static double? _validArmConfidence(
    PoseDetectionResult pose, {
    required PoseJoint shoulder,
    required PoseJoint elbow,
    required PoseJoint wrist,
    required double minConfidence,
  }) {
    final s = pose.landmarks[shoulder];
    final e = pose.landmarks[elbow];
    final w = pose.landmarks[wrist];
    if (s == null || e == null || w == null) return null;
    if (s.likelihood < minConfidence ||
        e.likelihood < minConfidence ||
        w.likelihood < minConfidence) {
      return null;
    }
    return (s.likelihood + e.likelihood + w.likelihood) / 3.0;
  }
}
