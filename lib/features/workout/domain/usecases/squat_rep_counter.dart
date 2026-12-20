import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/squat_state.dart';

/// Pure-Dart state machine that counts complete squat repetitions from knee
/// angles using hysteresis and consecutive-frame debouncing.
///
/// Thresholds follow `docs/PLAN.md`:
/// - Standing: knee angle `>= 160°`
/// - Bottom (full depth): knee angle `< 100°`
///
/// Deadbands (`descendingThreshold = 148°`, `ascendingThreshold = 112°`) and
/// [confirmationFrames] prevent threshold jitter from oscillating states or
/// double-counting reps.
class SquatRepCounter {
  SquatRepCounter({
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
  SquatPhase _phase = SquatPhase.standing;
  SquatFeedback _feedback = SquatFeedback.ready;
  bool _isTracking = false;
  double? _lastAngle;
  DateTime? _repStartedAt;

  // Debounce tracker for the next candidate phase transition.
  SquatPhase? _pendingPhase;
  int _pendingCount = 0;

  /// Current immutable state snapshot.
  SquatSnapshot get snapshot => SquatSnapshot(
    repCount: _repCount,
    phase: _phase,
    feedback: _feedback,
    isTracking: _isTracking,
    kneeAngle: _lastAngle,
  );

  /// Extracts the knee angle from [pose], averaging left and right legs when
  /// both are available and falling back to whichever side is visible.
  static double? extractKneeAngle(
    PoseDetectionResult pose, {
    double minConfidence = JointAngleCalculator.defaultMinConfidence,
  }) {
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

    if (left != null && right != null) {
      return (left + right) / 2.0;
    }
    return left ?? right;
  }

  /// Processes a single knee angle measurement in degrees.
  ///
  /// Passing `null` (or a non-finite value) marks tracking inactive without
  /// losing the current rep count or active phase. When [isInPosition] is
  /// `false`, any in-progress rep cycle is cancelled while keeping [repCount].
  SquatSnapshot update(
    double? kneeAngle, {
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _phase = SquatPhase.standing;
      _feedback = SquatFeedback.notInPosition;
      _repStartedAt = null;
      _lastAngle = null;
      _clearPendingTransition();
      return snapshot;
    }

    if (kneeAngle == null || !kneeAngle.isFinite) {
      _isTracking = false;
      _feedback = SquatFeedback.noPerson;
      _clearPendingTransition();
      return snapshot;
    }

    _isTracking = true;
    _lastAngle = kneeAngle;
    final now = timestamp ?? DateTime.now();

    switch (_phase) {
      case SquatPhase.standing:
        if (kneeAngle <= descendingThreshold) {
          if (_confirmTransition(SquatPhase.descending)) {
            _phase = SquatPhase.descending;
            _repStartedAt = now;
            _feedback = SquatFeedback.goDeeper;
          }
        } else {
          _clearPendingTransition();
          if (_feedback == SquatFeedback.noPerson ||
              _feedback == SquatFeedback.notInPosition) {
            _feedback = SquatFeedback.ready;
          }
        }

      case SquatPhase.descending:
        if (kneeAngle < bottomThreshold) {
          if (_confirmTransition(SquatPhase.bottom)) {
            _phase = SquatPhase.bottom;
            _feedback = SquatFeedback.goodDepth;
          }
        } else if (kneeAngle >= standingThreshold) {
          // Returned to standing without reaching full depth: no rep counted.
          if (_confirmTransition(SquatPhase.standing)) {
            _phase = SquatPhase.standing;
            _repStartedAt = null;
            _feedback = SquatFeedback.goDeeper;
          }
        } else {
          _clearPendingTransition();
          _feedback = SquatFeedback.goDeeper;
        }

      case SquatPhase.bottom:
        if (kneeAngle >= ascendingThreshold) {
          if (_confirmTransition(SquatPhase.ascending)) {
            _phase = SquatPhase.ascending;
            _feedback = SquatFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = SquatFeedback.goodDepth;
        }

      case SquatPhase.ascending:
        if (kneeAngle >= standingThreshold) {
          if (_confirmTransition(SquatPhase.standing)) {
            _phase = SquatPhase.standing;
            final startedAt = _repStartedAt;
            _repStartedAt = null;
            final elapsedOk =
                minRepDuration == Duration.zero ||
                startedAt == null ||
                now.difference(startedAt) >= minRepDuration;
            if (elapsedOk) {
              _repCount++;
              _feedback = SquatFeedback.repCounted;
            } else {
              _feedback = SquatFeedback.ready;
            }
          }
        } else if (kneeAngle < bottomThreshold) {
          // Dropped back to bottom before finishing the rep.
          if (_confirmTransition(SquatPhase.bottom)) {
            _phase = SquatPhase.bottom;
            _feedback = SquatFeedback.goodDepth;
          }
        } else {
          _clearPendingTransition();
          _feedback = SquatFeedback.goodDepth;
        }
    }

    return snapshot;
  }

  /// Resets rep count, phase, feedback, and debounce state.
  void reset() {
    _repCount = 0;
    _phase = SquatPhase.standing;
    _feedback = SquatFeedback.ready;
    _isTracking = false;
    _lastAngle = null;
    _repStartedAt = null;
    _clearPendingTransition();
  }

  bool _confirmTransition(SquatPhase target) {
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
