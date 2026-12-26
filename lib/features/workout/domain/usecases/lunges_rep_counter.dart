import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/lunges_state.dart';

/// Selected front-leg angle and metadata extracted from a pose frame.
class LungesLegReading {
  const LungesLegReading({this.angle, this.side});

  final double? angle;
  final BodySide? side;
}

/// Pure-Dart state machine that counts complete lunge repetitions from the
/// front knee angle (hip–knee–ankle) of the better-visible leg using
/// hysteresis deadbands and consecutive-frame debouncing.
///
/// Thresholds:
/// - Standing: knee angle `>= 160°`
/// - Bottom (full depth): knee angle `<= 100°`
///
/// Deadbands (`descendingThreshold = 148°`, `ascendingThreshold = 112°`) and
/// [confirmationFrames] (`2` frames) prevent jitter from oscillating states
/// or double-counting reps.
class LungesRepCounter {
  LungesRepCounter({
    this.standingThreshold = 160.0,
    this.descendingThreshold = 148.0,
    this.bottomThreshold = 100.0,
    this.ascendingThreshold = 112.0,
    this.confirmationFrames = 2,
    this.minRepDuration = Duration.zero,
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         bottomThreshold < ascendingThreshold &&
             ascendingThreshold < descendingThreshold &&
             descendingThreshold < standingThreshold,
         'Thresholds must satisfy bottom < ascending < descending < standing',
       );

  final double standingThreshold;
  final double descendingThreshold;
  final double bottomThreshold;
  final double ascendingThreshold;
  final int confirmationFrames;
  final Duration minRepDuration;

  int _repCount = 0;
  LungesPhase _phase = LungesPhase.standing;
  LungesFeedback _feedback = LungesFeedback.ready;
  bool _isTracking = false;
  double? _lastAngle;
  BodySide? _lastSide;
  DateTime? _repStartedAt;

  // Debounce tracker for the next candidate phase transition.
  LungesPhase? _pendingPhase;
  int _pendingCount = 0;

  /// Current immutable state snapshot.
  LungesSnapshot get snapshot => LungesSnapshot(
    repCount: _repCount,
    phase: _phase,
    feedback: _feedback,
    isTracking: _isTracking,
    frontKneeAngle: _lastAngle,
    activeSide: _lastSide,
  );

  /// Extracts the hip–knee–ankle angle of the better-visible leg in [pose].
  ///
  /// Scores each side by the mean landmark likelihood of hip, knee, and ankle,
  /// requiring all three landmarks to meet [minConfidence].
  static LungesLegReading selectBestLeg(
    PoseDetectionResult pose, {
    double minConfidence = JointAngleCalculator.defaultMinConfidence,
  }) {
    final left = _scoredLeg(pose, BodySide.left, minConfidence);
    final right = _scoredLeg(pose, BodySide.right, minConfidence);

    if (left == null && right == null) {
      return const LungesLegReading();
    }
    if (right == null) {
      return LungesLegReading(angle: left!.angle, side: BodySide.left);
    }
    if (left == null) {
      return LungesLegReading(angle: right.angle, side: BodySide.right);
    }

    return left.confidence >= right.confidence
        ? LungesLegReading(angle: left.angle, side: BodySide.left)
        : LungesLegReading(angle: right.angle, side: BodySide.right);
  }

  /// Convenience wrapper returning only the front knee angle in degrees.
  static double? extractFrontKneeAngle(
    PoseDetectionResult pose, {
    double minConfidence = JointAngleCalculator.defaultMinConfidence,
  }) => selectBestLeg(pose, minConfidence: minConfidence).angle;

  /// Processes a single front knee angle measurement in degrees.
  ///
  /// Passing `null` (or a non-finite value) pauses tracking safely without
  /// losing the current rep count or active phase. When [isInPosition] is
  /// `false`, any in-progress rep cycle is cancelled while keeping [repCount].
  LungesSnapshot update(
    double? frontKneeAngle, {
    BodySide? activeSide,
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _phase = LungesPhase.standing;
      _feedback = LungesFeedback.notInPosition;
      _repStartedAt = null;
      _lastAngle = null;
      _lastSide = null;
      _clearPendingTransition();
      return snapshot;
    }

    if (frontKneeAngle == null || !frontKneeAngle.isFinite) {
      _isTracking = false;
      _feedback = LungesFeedback.noPerson;
      _clearPendingTransition();
      return snapshot;
    }

    _isTracking = true;
    _lastAngle = frontKneeAngle;
    _lastSide = activeSide ?? _lastSide;
    final now = timestamp ?? DateTime.now();

    switch (_phase) {
      case LungesPhase.standing:
        if (frontKneeAngle <= descendingThreshold) {
          if (_confirmTransition(LungesPhase.descending)) {
            _phase = LungesPhase.descending;
            _repStartedAt = now;
            _feedback = LungesFeedback.goDeeper;
          }
        } else {
          _clearPendingTransition();
          if (_feedback == LungesFeedback.noPerson ||
              _feedback == LungesFeedback.notInPosition) {
            _feedback = LungesFeedback.ready;
          }
        }

      case LungesPhase.descending:
        if (frontKneeAngle <= bottomThreshold) {
          if (_confirmTransition(LungesPhase.bottom)) {
            _phase = LungesPhase.bottom;
            _feedback = LungesFeedback.goodDepth;
          }
        } else if (frontKneeAngle >= standingThreshold) {
          // Returned to standing without reaching full depth: reject half-rep.
          if (_confirmTransition(LungesPhase.standing)) {
            _phase = LungesPhase.standing;
            _repStartedAt = null;
            _feedback = LungesFeedback.goDeeper;
          }
        } else {
          _clearPendingTransition();
          _feedback = LungesFeedback.goDeeper;
        }

      case LungesPhase.bottom:
        if (frontKneeAngle >= ascendingThreshold) {
          if (_confirmTransition(LungesPhase.ascending)) {
            _phase = LungesPhase.ascending;
            _feedback = LungesFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = LungesFeedback.goodDepth;
        }

      case LungesPhase.ascending:
        if (frontKneeAngle >= standingThreshold) {
          if (_confirmTransition(LungesPhase.standing)) {
            _phase = LungesPhase.standing;
            final startedAt = _repStartedAt;
            _repStartedAt = null;
            final elapsedOk =
                minRepDuration == Duration.zero ||
                startedAt == null ||
                now.difference(startedAt) >= minRepDuration;
            if (elapsedOk) {
              _repCount++;
              _feedback = LungesFeedback.repCounted;
            } else {
              _feedback = LungesFeedback.ready;
            }
          }
        } else if (frontKneeAngle <= bottomThreshold) {
          // Dropped back to bottom before finishing the rep.
          if (_confirmTransition(LungesPhase.bottom)) {
            _phase = LungesPhase.bottom;
            _feedback = LungesFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = LungesFeedback.goodDepth;
        }
    }

    return snapshot;
  }

  /// Resets rep count, phase, feedback, and debounce state.
  void reset() {
    _repCount = 0;
    _phase = LungesPhase.standing;
    _feedback = LungesFeedback.ready;
    _isTracking = false;
    _lastAngle = null;
    _lastSide = null;
    _repStartedAt = null;
    _clearPendingTransition();
  }

  bool _confirmTransition(LungesPhase target) {
    if (_pendingPhase == target) {
      _pendingCount++;
    } else {
      _pendingPhase = target;
      _pendingCount = 1;
    }

    if (_pendingCount >= confirmationFrames) {
      _clearPendingTransition();
      return true;
    }
    return false;
  }

  void _clearPendingTransition() {
    _pendingPhase = null;
    _pendingCount = 0;
  }

  static _ScoredLeg? _scoredLeg(
    PoseDetectionResult pose,
    BodySide side,
    double minConfidence,
  ) {
    final hipJoint = side == BodySide.left
        ? PoseJoint.leftHip
        : PoseJoint.rightHip;
    final kneeJoint = side == BodySide.left
        ? PoseJoint.leftKnee
        : PoseJoint.rightKnee;
    final ankleJoint = side == BodySide.left
        ? PoseJoint.leftAnkle
        : PoseJoint.rightAnkle;

    final hip = pose.landmarks[hipJoint];
    final knee = pose.landmarks[kneeJoint];
    final ankle = pose.landmarks[ankleJoint];
    if (hip == null || knee == null || ankle == null) return null;
    if (hip.likelihood < minConfidence ||
        knee.likelihood < minConfidence ||
        ankle.likelihood < minConfidence) {
      return null;
    }

    final angle = JointAngleCalculator.kneeAngle(
      pose,
      side: side,
      minConfidence: minConfidence,
    );
    if (angle == null) return null;

    final confidence = (hip.likelihood + knee.likelihood + ankle.likelihood) / 3.0;
    return _ScoredLeg(angle: angle, confidence: confidence);
  }
}

class _ScoredLeg {
  const _ScoredLeg({required this.angle, required this.confidence});

  final double angle;
  final double confidence;
}
