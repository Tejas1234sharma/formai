import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/mountain_climbers_state.dart';

/// Per-leg knee angles extracted from a single mountain climbers frame.
class MountainClimbersSignals {
  const MountainClimbersSignals({this.leftKneeAngle, this.rightKneeAngle});

  final double? leftKneeAngle;
  final double? rightKneeAngle;
}

/// Pure-Dart state machine counting alternating knee-to-chest drives in a
/// side-view high plank using **knee angles (`hip–knee–ankle`)**.
///
/// Why knee angle instead of 2D hip–knee distance?
/// - In pure side view, the femur rotates in the camera plane so its 2D
///   `hip–knee` length stays nearly constant (only foreshortening shrinks it).
/// - Knee angle drops sharply and reliably from `~165–180°` (extended) to
///   `< 90°` (knee driven toward chest), is scale/distance invariant, and
///   requires no initial baseline calibration.
///
/// Thresholds:
/// - **Knee in (count)**: `kneeAngle < 90°` (2-frame debounce)
/// - **Extended (re-arm)**: `kneeAngle > 140°` before the same leg can count again
/// - **Half-rep rejection**: bending below `128°` and extending back past `140°`
///   without reaching `< 90°` does not count and cues `"Knee to chest"`.
class MountainClimbersRepCounter {
  MountainClimbersRepCounter({
    this.inThreshold = 90.0,
    this.attemptThreshold = 128.0,
    this.extendedThreshold = 140.0,
    this.confirmationFrames = 2,
    this.minDriveInterval = const Duration(milliseconds: 200),
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         inThreshold < attemptThreshold && attemptThreshold < extendedThreshold,
         'Thresholds must satisfy in < attempt < extended',
       );

  final double inThreshold;
  final double attemptThreshold;
  final double extendedThreshold;
  final int confirmationFrames;
  final Duration minDriveInterval;

  int _repCount = 0;
  BodySide? _lastLeg;
  MountainClimbersFeedback _feedback = MountainClimbersFeedback.ready;
  bool _isTracking = false;
  DateTime? _lastDriveCountedAt;

  final _ClimberLegTracker _left = _ClimberLegTracker();
  final _ClimberLegTracker _right = _ClimberLegTracker();

  /// Current immutable state snapshot.
  MountainClimbersSnapshot get snapshot => MountainClimbersSnapshot(
    repCount: _repCount,
    leftPhase: _left.phase,
    rightPhase: _right.phase,
    lastLeg: _lastLeg,
    feedback: _feedback,
    isTracking: _isTracking,
    leftKneeAngle: _left.lastAngle,
    rightKneeAngle: _right.lastAngle,
  );

  /// Extracts left and right hip–knee–ankle angles from [pose].
  static MountainClimbersSignals? extractSignals(
    PoseDetectionResult? pose, {
    double minConfidence = JointAngleCalculator.defaultMinConfidence,
  }) {
    if (pose == null || pose.landmarks.isEmpty) return null;

    final left = JointAngleCalculator.kneeAngle(
      pose,
      side: BodySide.left,
      minConfidence: minConfidence,
    );
    final right = JointAngleCalculator.kneeAngle(
      pose,
      side: BodySide.right,
      minConfidence: minConfidence,
    );
    if (left == null && right == null) return null;

    return MountainClimbersSignals(leftKneeAngle: left, rightKneeAngle: right);
  }

  /// Processes a single frame of left and right knee angles in degrees.
  ///
  /// Passing `null` for both angles pauses counting safely without losing
  /// [repCount] or leg phases. When [isInPosition] is `false`, pending
  /// transitions clear and legs reset while preserving [repCount].
  MountainClimbersSnapshot update({
    required double? leftKneeAngle,
    required double? rightKneeAngle,
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _feedback = MountainClimbersFeedback.notInPosition;
      _left.resetCycle();
      _right.resetCycle();
      return snapshot;
    }

    final leftValid = leftKneeAngle != null && leftKneeAngle.isFinite;
    final rightValid = rightKneeAngle != null && rightKneeAngle.isFinite;
    if (!leftValid && !rightValid) {
      _isTracking = false;
      _feedback = MountainClimbersFeedback.noPerson;
      _left.clearPending();
      _right.clearPending();
      return snapshot;
    }

    _isTracking = true;
    final now = timestamp ?? DateTime.now();

    var counted = false;
    var halfRep = false;

    if (leftValid) {
      final event = _updateLeg(_left, leftKneeAngle, BodySide.left, now);
      if (event == _DriveEvent.counted) counted = true;
      if (event == _DriveEvent.halfRep) halfRep = true;
    } else {
      _left.clearPending();
    }

    if (rightValid) {
      final event = _updateLeg(_right, rightKneeAngle, BodySide.right, now);
      if (event == _DriveEvent.counted) counted = true;
      if (event == _DriveEvent.halfRep) halfRep = true;
    } else {
      _right.clearPending();
    }

    if (counted) {
      _feedback = MountainClimbersFeedback.repCounted;
    } else if (halfRep) {
      _feedback = MountainClimbersFeedback.kneeToChest;
    } else if (_left.phase == MountainClimbersLegPhase.kneeIn ||
        _right.phase == MountainClimbersLegPhase.kneeIn) {
      _feedback = MountainClimbersFeedback.goodForm;
    } else if (_feedback == MountainClimbersFeedback.noPerson ||
        _feedback == MountainClimbersFeedback.notInPosition) {
      _feedback = MountainClimbersFeedback.ready;
    }

    return snapshot;
  }

  /// Resets total count, both leg states, feedback, and debounce trackers.
  void reset() {
    _repCount = 0;
    _lastLeg = null;
    _feedback = MountainClimbersFeedback.ready;
    _isTracking = false;
    _lastDriveCountedAt = null;
    _left.resetCycle();
    _right.resetCycle();
  }

  _DriveEvent _updateLeg(
    _ClimberLegTracker leg,
    double angle,
    BodySide side,
    DateTime now,
  ) {
    leg.lastAngle = angle;

    switch (leg.phase) {
      case MountainClimbersLegPhase.extended:
        if (angle < inThreshold) {
          if (leg.confirm(MountainClimbersLegPhase.kneeIn, confirmationFrames)) {
            leg.phase = MountainClimbersLegPhase.kneeIn;
            return _tryCountDrive(side, now);
          }
        } else if (angle <= attemptThreshold) {
          if (leg.confirm(
            MountainClimbersLegPhase.driving,
            confirmationFrames,
          )) {
            leg.phase = MountainClimbersLegPhase.driving;
          }
        } else {
          leg.clearPending();
        }

      case MountainClimbersLegPhase.driving:
        if (angle < inThreshold) {
          if (leg.confirm(MountainClimbersLegPhase.kneeIn, confirmationFrames)) {
            leg.phase = MountainClimbersLegPhase.kneeIn;
            return _tryCountDrive(side, now);
          }
        } else if (angle > extendedThreshold) {
          // Extended back out without reaching < 90° -> reject half-rep.
          if (leg.confirm(
            MountainClimbersLegPhase.extended,
            confirmationFrames,
          )) {
            leg.phase = MountainClimbersLegPhase.extended;
            return _DriveEvent.halfRep;
          }
        } else {
          leg.clearPending();
        }

      case MountainClimbersLegPhase.kneeIn:
        // Same leg MUST extend back out (> 140°) before counting again.
        if (angle > extendedThreshold) {
          if (leg.confirm(
            MountainClimbersLegPhase.extended,
            confirmationFrames,
          )) {
            leg.phase = MountainClimbersLegPhase.extended;
          }
        } else {
          leg.clearPending();
        }
    }

    return _DriveEvent.none;
  }

  _DriveEvent _tryCountDrive(BodySide side, DateTime now) {
    final lastAt = _lastDriveCountedAt;
    if (minDriveInterval != Duration.zero &&
        lastAt != null &&
        now.difference(lastAt) < minDriveInterval) {
      return _DriveEvent.none;
    }
    _lastDriveCountedAt = now;
    _lastLeg = side;
    _repCount++;
    return _DriveEvent.counted;
  }
}

enum _DriveEvent { none, counted, halfRep }

class _ClimberLegTracker {
  MountainClimbersLegPhase phase = MountainClimbersLegPhase.extended;
  double? lastAngle;
  MountainClimbersLegPhase? _pendingPhase;
  int _pendingCount = 0;

  bool confirm(MountainClimbersLegPhase target, int requiredFrames) {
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
    phase = MountainClimbersLegPhase.extended;
    lastAngle = null;
    clearPending();
  }
}
