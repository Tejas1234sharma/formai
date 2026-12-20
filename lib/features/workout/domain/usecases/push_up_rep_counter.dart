import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/push_up_state.dart';

/// Pure-Dart state machine that counts complete push-up repetitions from elbow
/// angles using hysteresis and consecutive-frame debouncing.
///
/// Thresholds follow `docs/PLAN.md`:
/// - Top / arms extended: elbow angle `>= 160°`
/// - Bottom (full depth): elbow angle `< 90°`
///
/// Deadbands (`descendingThreshold = 145°`, `ascendingThreshold = 105°`) and
/// [confirmationFrames] prevent threshold jitter from oscillating states or
/// double-counting reps.
class PushUpRepCounter {
  PushUpRepCounter({
    this.upThreshold = 160.0,
    this.descendingThreshold = 145.0,
    this.bottomThreshold = 90.0,
    this.ascendingThreshold = 105.0,
    this.confirmationFrames = 2,
    this.minRepDuration = Duration.zero,
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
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
  final Duration minRepDuration;

  int _repCount = 0;
  PushUpPhase _phase = PushUpPhase.up;
  PushUpFeedback _feedback = PushUpFeedback.ready;
  bool _isTracking = false;
  double? _lastAngle;
  DateTime? _repStartedAt;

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
  );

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
  /// Passing `null` (or a non-finite value) marks tracking inactive without
  /// losing the current rep count or active phase. When [isInPosition] is
  /// `false` (for example, standing upright), any in-progress rep cycle is
  /// cancelled while preserving [repCount].
  PushUpSnapshot update(
    double? elbowAngle, {
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _phase = PushUpPhase.up;
      _feedback = PushUpFeedback.notInPosition;
      _repStartedAt = null;
      _lastAngle = null;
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
    final now = timestamp ?? DateTime.now();

    switch (_phase) {
      case PushUpPhase.up:
        if (elbowAngle <= descendingThreshold) {
          if (_confirmTransition(PushUpPhase.descending)) {
            _phase = PushUpPhase.descending;
            _repStartedAt = now;
            _feedback = PushUpFeedback.goLower;
          }
        } else {
          _clearPendingTransition();
          if (_feedback == PushUpFeedback.noPerson ||
              _feedback == PushUpFeedback.notInPosition) {
            _feedback = PushUpFeedback.ready;
          }
        }

      case PushUpPhase.descending:
        if (elbowAngle < bottomThreshold) {
          if (_confirmTransition(PushUpPhase.bottom)) {
            _phase = PushUpPhase.bottom;
            _feedback = PushUpFeedback.goodDepth;
          }
        } else if (elbowAngle >= upThreshold) {
          // Returned to top without reaching full depth: no rep counted.
          if (_confirmTransition(PushUpPhase.up)) {
            _phase = PushUpPhase.up;
            _repStartedAt = null;
            _feedback = PushUpFeedback.goLower;
          }
        } else {
          _clearPendingTransition();
          _feedback = PushUpFeedback.goLower;
        }

      case PushUpPhase.bottom:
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
        if (elbowAngle >= upThreshold) {
          if (_confirmTransition(PushUpPhase.up)) {
            _phase = PushUpPhase.up;
            final startedAt = _repStartedAt;
            _repStartedAt = null;
            final elapsedOk =
                minRepDuration == Duration.zero ||
                startedAt == null ||
                now.difference(startedAt) >= minRepDuration;
            if (elapsedOk) {
              _repCount++;
              _feedback = PushUpFeedback.repCounted;
            } else {
              _feedback = PushUpFeedback.ready;
            }
          }
        } else if (elbowAngle < bottomThreshold) {
          // Dropped back to bottom before finishing the rep.
          if (_confirmTransition(PushUpPhase.bottom)) {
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
    _phase = PushUpPhase.up;
    _feedback = PushUpFeedback.ready;
    _isTracking = false;
    _lastAngle = null;
    _repStartedAt = null;
    _clearPendingTransition();
  }

  bool _confirmTransition(PushUpPhase target) {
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
}
