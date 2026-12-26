import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../entities/high_knees_state.dart';

/// Normalized knee-height signals extracted from a single high knees frame.
class HighKneesSignals {
  const HighKneesSignals({
    this.leftLiftRatio,
    this.rightLiftRatio,
    this.torsoLength,
  });

  /// `(leftHip.y - leftKnee.y) / torsoLength`.
  /// `>= 0.0` means the left knee is at or above hip level.
  final double? leftLiftRatio;

  /// `(rightHip.y - rightKnee.y) / torsoLength`.
  /// `>= 0.0` means the right knee is at or above hip level.
  final double? rightLiftRatio;

  /// Reference torso length in image pixels used to normalize lift height.
  final double? torsoLength;
}

/// Pure-Dart state machine counting each alternating high-knee raise
/// (left up = 1, right up = 2, ...).
///
/// Signals (upright image coords, `+y` downward):
/// - `liftRatio = (hip.y - knee.y) / torsoLength`
/// - **Up**: `liftRatio >= 0.0` (`knee.y <= hip.y`, knee at or above hip level)
/// - **Down (re-arm)**: `liftRatio <= -0.18` (knee drops clearly below hip
///   level + deadband before the same leg can count again)
/// - **Half-rep rejection**: raising into `[-0.45, 0.0)` and dropping back down
///   below `-0.55` without reaching hip level does not count and cues
///   [HighKneesFeedback.kneesHigher] (`"Knees higher"`).
class HighKneesRepCounter {
  HighKneesRepCounter({
    this.upThreshold = 0.0,
    this.downDeadband = -0.18,
    this.attemptThreshold = -0.45,
    this.attemptResetThreshold = -0.55,
    this.confirmationFrames = 2,
    this.minStepInterval = const Duration(milliseconds: 200),
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         attemptResetThreshold < attemptThreshold &&
             attemptThreshold < downDeadband &&
             downDeadband < upThreshold,
         'Thresholds must satisfy attemptReset < attempt < down < up',
       );

  final double upThreshold;
  final double downDeadband;
  final double attemptThreshold;
  final double attemptResetThreshold;
  final int confirmationFrames;
  final Duration minStepInterval;

  int _repCount = 0;
  BodySide? _lastLeg;
  HighKneesFeedback _feedback = HighKneesFeedback.ready;
  bool _isTracking = false;
  DateTime? _lastStepCountedAt;

  final _LegTracker _left = _LegTracker();
  final _LegTracker _right = _LegTracker();

  /// Current immutable state snapshot.
  HighKneesSnapshot get snapshot => HighKneesSnapshot(
    repCount: _repCount,
    leftPhase: _left.phase,
    rightPhase: _right.phase,
    lastLeg: _lastLeg,
    feedback: _feedback,
    isTracking: _isTracking,
    leftLiftRatio: _left.lastRatio,
    rightLiftRatio: _right.lastRatio,
  );

  /// Extracts normalized left/right knee lift ratios from [pose].
  ///
  /// Uses torso length (`midShoulder` to `midHip`) as a distance-invariant
  /// scale factor. Returns `null` if shoulders/hips are missing or invalid.
  static HighKneesSignals? extractSignals(
    PoseDetectionResult? pose, {
    double minConfidence = 0.55,
  }) {
    if (pose == null || pose.landmarks.isEmpty) return null;

    bool ok(dynamic pt) =>
        pt != null &&
        pt.likelihood >= minConfidence &&
        pt.x.isFinite &&
        pt.y.isFinite;

    final ls = pose.landmarks[PoseJoint.leftShoulder];
    final rs = pose.landmarks[PoseJoint.rightShoulder];
    final lh = pose.landmarks[PoseJoint.leftHip];
    final rh = pose.landmarks[PoseJoint.rightHip];
    final lk = pose.landmarks[PoseJoint.leftKnee];
    final rk = pose.landmarks[PoseJoint.rightKnee];

    final hasLeftTorso = ok(ls) && ok(lh);
    final hasRightTorso = ok(rs) && ok(rh);
    if (!hasLeftTorso && !hasRightTorso) return null;

    double dist(double dx, double dy) => math.sqrt(dx * dx + dy * dy);
    double torsoLength;
    if (hasLeftTorso && hasRightTorso) {
      final msx = (ls!.x + rs!.x) / 2.0;
      final msy = (ls.y + rs.y) / 2.0;
      final mhx = (lh!.x + rh!.x) / 2.0;
      final mhy = (lh.y + rh.y) / 2.0;
      torsoLength = dist(mhx - msx, mhy - msy);
    } else if (hasLeftTorso) {
      torsoLength = dist(lh!.x - ls!.x, lh.y - ls.y);
    } else {
      torsoLength = dist(rh!.x - rs!.x, rh.y - rs.y);
    }

    if (!torsoLength.isFinite || torsoLength < 1e-3) return null;

    final leftRatio = (ok(lh) && ok(lk)) ? (lh!.y - lk!.y) / torsoLength : null;
    final rightRatio = (ok(rh) && ok(rk)) ? (rh!.y - rk!.y) / torsoLength : null;

    if (leftRatio == null && rightRatio == null) return null;
    return HighKneesSignals(
      leftLiftRatio: leftRatio,
      rightLiftRatio: rightRatio,
      torsoLength: torsoLength,
    );
  }

  /// Processes one frame of left/right normalized knee lift ratios.
  ///
  /// Passing `null` for both ratios pauses counting safely without losing
  /// [repCount] or leg phases. When [isInPosition] is `false`, pending
  /// transitions clear and tracking pauses while preserving [repCount].
  HighKneesSnapshot update({
    required double? leftLiftRatio,
    required double? rightLiftRatio,
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _feedback = HighKneesFeedback.notInPosition;
      _left.resetCycle();
      _right.resetCycle();
      return snapshot;
    }

    final leftValid = leftLiftRatio != null && leftLiftRatio.isFinite;
    final rightValid = rightLiftRatio != null && rightLiftRatio.isFinite;
    if (!leftValid && !rightValid) {
      _isTracking = false;
      _feedback = HighKneesFeedback.noPerson;
      _left.clearPending();
      _right.clearPending();
      return snapshot;
    }

    _isTracking = true;
    final now = timestamp ?? DateTime.now();

    var countedThisFrame = false;
    var halfRepThisFrame = false;

    if (leftValid) {
      final event = _updateLeg(_left, leftLiftRatio, BodySide.left, now);
      if (event == _LegEvent.counted) countedThisFrame = true;
      if (event == _LegEvent.halfRep) halfRepThisFrame = true;
    } else {
      _left.clearPending();
    }

    if (rightValid) {
      final event = _updateLeg(_right, rightLiftRatio, BodySide.right, now);
      if (event == _LegEvent.counted) countedThisFrame = true;
      if (event == _LegEvent.halfRep) halfRepThisFrame = true;
    } else {
      _right.clearPending();
    }

    if (countedThisFrame) {
      _feedback = HighKneesFeedback.repCounted;
    } else if (halfRepThisFrame) {
      _feedback = HighKneesFeedback.kneesHigher;
    } else if (_left.phase == HighKneesLegPhase.up ||
        _right.phase == HighKneesLegPhase.up) {
      _feedback = HighKneesFeedback.goodForm;
    } else if (_feedback == HighKneesFeedback.noPerson ||
        _feedback == HighKneesFeedback.notInPosition) {
      _feedback = HighKneesFeedback.ready;
    }

    return snapshot;
  }

  /// Resets total count, both leg states, feedback, and debounce trackers.
  void reset() {
    _repCount = 0;
    _lastLeg = null;
    _feedback = HighKneesFeedback.ready;
    _isTracking = false;
    _lastStepCountedAt = null;
    _left.resetAll();
    _right.resetAll();
  }

  _LegEvent _updateLeg(
    _LegTracker leg,
    double ratio,
    BodySide side,
    DateTime now,
  ) {
    leg.lastRatio = ratio;

    switch (leg.phase) {
      case HighKneesLegPhase.down:
        if (ratio >= upThreshold) {
          if (leg.confirm(HighKneesLegPhase.up, confirmationFrames)) {
            leg.phase = HighKneesLegPhase.up;
            return _tryCountStep(side, now);
          }
        } else if (ratio >= attemptThreshold) {
          if (leg.confirm(HighKneesLegPhase.raising, confirmationFrames)) {
            leg.phase = HighKneesLegPhase.raising;
          }
        } else {
          leg.clearPending();
        }

      case HighKneesLegPhase.raising:
        if (ratio >= upThreshold) {
          if (leg.confirm(HighKneesLegPhase.up, confirmationFrames)) {
            leg.phase = HighKneesLegPhase.up;
            return _tryCountStep(side, now);
          }
        } else if (ratio <= attemptResetThreshold) {
          // Dropped back down without ever reaching hip height -> half-rep!
          if (leg.confirm(HighKneesLegPhase.down, confirmationFrames)) {
            leg.phase = HighKneesLegPhase.down;
            return _LegEvent.halfRep;
          }
        } else {
          leg.clearPending();
        }

      case HighKneesLegPhase.up:
        // Same leg MUST return clearly below hip level + deadband before it
        // can count again (prevents jitter double-counting).
        if (ratio <= downDeadband) {
          if (leg.confirm(HighKneesLegPhase.down, confirmationFrames)) {
            leg.phase = HighKneesLegPhase.down;
          }
        } else {
          leg.clearPending();
        }
    }

    return _LegEvent.none;
  }

  _LegEvent _tryCountStep(BodySide side, DateTime now) {
    final lastAt = _lastStepCountedAt;
    if (minStepInterval != Duration.zero &&
        lastAt != null &&
        now.difference(lastAt) < minStepInterval) {
      return _LegEvent.none;
    }
    _lastStepCountedAt = now;
    _lastLeg = side;
    _repCount++;
    return _LegEvent.counted;
  }
}

enum _LegEvent { none, counted, halfRep }

class _LegTracker {
  HighKneesLegPhase phase = HighKneesLegPhase.down;
  double? lastRatio;
  HighKneesLegPhase? _pendingPhase;
  int _pendingCount = 0;

  bool confirm(HighKneesLegPhase target, int requiredFrames) {
    if (_pendingPhase == target) {
      _pendingCount++;
    } else {
      _pendingPhase = target;
      _pendingCount = 1;
    }
    if (_pendingCount >= requiredFrames) {
      clearPending();
      return true;
    }
    return false;
  }

  void clearPending() {
    _pendingPhase = null;
    _pendingCount = 0;
  }

  void resetCycle() {
    phase = HighKneesLegPhase.down;
    lastRatio = null;
    clearPending();
  }

  void resetAll() {
    resetCycle();
  }
}
