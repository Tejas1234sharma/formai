import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../entities/jumping_jacks_state.dart';

/// Extracted front-view signals for a single jumping jacks frame.
class JumpingJacksSignals {
  const JumpingJacksSignals({
    required this.armsOpen,
    required this.armsClosed,
    required this.ankleSpreadRatio,
    required this.leftWristClearance,
    required this.rightWristClearance,
    required this.shoulderWidth,
  });

  /// True when both wrists are strictly above head level (`wrist.y < nose.y`).
  final bool armsOpen;

  /// True when both wrists are below shoulder level (`wrist.y > shoulder.y`).
  final bool armsClosed;

  /// Horizontal ankle distance divided by horizontal shoulder width.
  final double ankleSpreadRatio;

  /// `nose.y - leftWrist.y` (positive = wrist above nose).
  final double leftWristClearance;

  /// `nose.y - rightWrist.y` (positive = wrist above nose).
  final double rightWristClearance;

  /// Horizontal distance between left and right shoulders.
  final double shoulderWidth;
}

/// Pure-Dart state machine counting complete jumping jack repetitions from
/// front-view landmarks using hysteresis deadbands and 2-frame debouncing.
///
/// Signals:
/// - **Open**: both wrists above head level (`wrist.y < nose.y`) **AND**
///   ankles spread wide (`ankleDistance > 1.5 × shoulderWidth`).
/// - **Closed**: both wrists below shoulders (`wrist.y > shoulder.y`) **AND**
///   ankles close (`ankleDistance < 0.8 × shoulderWidth`).
///
/// One rep = `closed` → `opening` → `open` → `closing` → `closed`.
/// Half-reps (arms only or legs only) never count and produce
/// [JumpingJacksFeedback.armsUpLegsOut] (`"Arms up, legs out together"`).
class JumpingJacksRepCounter {
  JumpingJacksRepCounter({
    this.openAnkleRatio = 1.50,
    this.closingAnkleRatio = 1.30,
    this.openingAnkleRatio = 1.05,
    this.closedAnkleRatio = 0.80,
    this.confirmationFrames = 2,
    this.minRepDuration = const Duration(milliseconds: 350),
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         closedAnkleRatio < openingAnkleRatio &&
             openingAnkleRatio < closingAnkleRatio &&
             closingAnkleRatio < openAnkleRatio,
         'Thresholds must satisfy closed < opening < closing < open',
       );

  final double openAnkleRatio;
  final double closingAnkleRatio;
  final double openingAnkleRatio;
  final double closedAnkleRatio;
  final int confirmationFrames;
  final Duration minRepDuration;

  int _repCount = 0;
  JumpingJacksPhase _phase = JumpingJacksPhase.closed;
  JumpingJacksFeedback _feedback = JumpingJacksFeedback.ready;
  bool _isTracking = false;
  double? _lastAnkleRatio;
  bool? _lastArmsUp;
  bool? _lastLegsWide;
  DateTime? _repStartedAt;

  // Debounce tracker for the next candidate phase transition.
  JumpingJacksPhase? _pendingPhase;
  int _pendingCount = 0;

  /// Current immutable state snapshot.
  JumpingJacksSnapshot get snapshot => JumpingJacksSnapshot(
    repCount: _repCount,
    phase: _phase,
    feedback: _feedback,
    isTracking: _isTracking,
    ankleSpreadRatio: _lastAnkleRatio,
    armsUp: _lastArmsUp,
    legsWide: _lastLegsWide,
  );

  /// Extracts front-view jumping jacks signals from [pose].
  ///
  /// Returns `null` if any required landmark (nose, shoulders, wrists, ankles)
  /// is missing, non-finite, or below [minConfidence].
  static JumpingJacksSignals? extractSignals(
    PoseDetectionResult? pose, {
    double minConfidence = 0.55,
  }) {
    if (pose == null || pose.landmarks.isEmpty) return null;

    final nose = pose.landmarks[PoseJoint.nose];
    final leftShoulder = pose.landmarks[PoseJoint.leftShoulder];
    final rightShoulder = pose.landmarks[PoseJoint.rightShoulder];
    final leftWrist = pose.landmarks[PoseJoint.leftWrist];
    final rightWrist = pose.landmarks[PoseJoint.rightWrist];
    final leftAnkle = pose.landmarks[PoseJoint.leftAnkle];
    final rightAnkle = pose.landmarks[PoseJoint.rightAnkle];

    final required = [
      nose,
      leftShoulder,
      rightShoulder,
      leftWrist,
      rightWrist,
      leftAnkle,
      rightAnkle,
    ];
    for (final pt in required) {
      if (pt == null ||
          pt.likelihood < minConfidence ||
          !pt.x.isFinite ||
          !pt.y.isFinite) {
        return null;
      }
    }

    final shoulderWidth = (leftShoulder!.x - rightShoulder!.x).abs();
    if (!shoulderWidth.isFinite || shoulderWidth < 1e-3) return null;

    final ankleDistance = (leftAnkle!.x - rightAnkle!.x).abs();
    final ratio = ankleDistance / shoulderWidth;
    if (!ratio.isFinite) return null;

    final lWrist = leftWrist!;
    final rWrist = rightWrist!;
    final nosePt = nose!;
    final lShoulder = leftShoulder;
    final rShoulder = rightShoulder;

    // In upright image coordinates, +y points downward:
    //   wrist.y < nose.y     => wrist above head level (open)
    //   wrist.y > shoulder.y => wrist below shoulder level (closed)
    final armsOpen = lWrist.y < nosePt.y && rWrist.y < nosePt.y;
    final armsClosed =
        lWrist.y > lShoulder.y && rWrist.y > rShoulder.y;

    return JumpingJacksSignals(
      armsOpen: armsOpen,
      armsClosed: armsClosed,
      ankleSpreadRatio: ratio,
      leftWristClearance: nosePt.y - lWrist.y,
      rightWristClearance: nosePt.y - rWrist.y,
      shoulderWidth: shoulderWidth,
    );
  }

  /// Processes a single frame of smoothed signals.
  ///
  /// Passing `null` (or non-finite [ankleSpreadRatio]) pauses counting safely
  /// without losing [repCount] or active phase. When [isInPosition] is `false`,
  /// any in-progress rep cycle is cancelled while preserving [repCount].
  JumpingJacksSnapshot update({
    required bool? armsOpen,
    required bool? armsClosed,
    required double? ankleSpreadRatio,
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (!isInPosition) {
      _isTracking = false;
      _phase = JumpingJacksPhase.closed;
      _feedback = JumpingJacksFeedback.notInPosition;
      _repStartedAt = null;
      _lastAnkleRatio = null;
      _lastArmsUp = null;
      _lastLegsWide = null;
      _clearPendingTransition();
      return snapshot;
    }

    if (armsOpen == null ||
        armsClosed == null ||
        ankleSpreadRatio == null ||
        !ankleSpreadRatio.isFinite) {
      _isTracking = false;
      _feedback = JumpingJacksFeedback.noPerson;
      _clearPendingTransition();
      return snapshot;
    }

    _isTracking = true;
    _lastAnkleRatio = ankleSpreadRatio;
    _lastArmsUp = armsOpen;
    final legsWide = ankleSpreadRatio > openAnkleRatio;
    final legsClosed = ankleSpreadRatio < closedAnkleRatio;
    _lastLegsWide = legsWide;

    final isFullOpen = armsOpen && legsWide;
    final isFullClosed = armsClosed && legsClosed;
    final isStartingOpen =
        armsOpen || !armsClosed || ankleSpreadRatio >= openingAnkleRatio;
    final isOnlyOneOpen =
        (armsOpen && !legsWide) || (!armsOpen && legsWide);
    final now = timestamp ?? DateTime.now();

    switch (_phase) {
      case JumpingJacksPhase.closed:
        if (isFullOpen) {
          // Ultra-fast rep: jumped directly from closed to full open.
          if (_confirmTransition(JumpingJacksPhase.open)) {
            _phase = JumpingJacksPhase.open;
            _repStartedAt = now;
            _feedback = JumpingJacksFeedback.goodForm;
          }
        } else if (isStartingOpen &&
            (armsOpen || ankleSpreadRatio >= openingAnkleRatio)) {
          if (_confirmTransition(JumpingJacksPhase.opening)) {
            _phase = JumpingJacksPhase.opening;
            _repStartedAt = now;
            _feedback = JumpingJacksFeedback.armsUpLegsOut;
          }
        } else {
          _clearPendingTransition();
          if (_feedback == JumpingJacksFeedback.noPerson ||
              _feedback == JumpingJacksFeedback.notInPosition) {
            _feedback = JumpingJacksFeedback.ready;
          }
        }

      case JumpingJacksPhase.opening:
        if (isFullOpen) {
          if (_confirmTransition(JumpingJacksPhase.open)) {
            _phase = JumpingJacksPhase.open;
            _feedback = JumpingJacksFeedback.goodForm;
          }
        } else if (isFullClosed) {
          // Returned to closed without ever hitting BOTH open conditions:
          // reject half-rep and cue synchronization.
          if (_confirmTransition(JumpingJacksPhase.closed)) {
            _phase = JumpingJacksPhase.closed;
            _repStartedAt = null;
            _feedback = JumpingJacksFeedback.armsUpLegsOut;
          }
        } else {
          _clearPendingTransition();
          if (isOnlyOneOpen) {
            _feedback = JumpingJacksFeedback.armsUpLegsOut;
          }
        }

      case JumpingJacksPhase.open:
        if (isFullClosed) {
          // Ultra-fast return directly from open to closed.
          if (_confirmTransition(JumpingJacksPhase.closed)) {
            _completeRep(now);
          }
        } else if (!armsOpen || ankleSpreadRatio <= closingAnkleRatio) {
          if (_confirmTransition(JumpingJacksPhase.closing)) {
            _phase = JumpingJacksPhase.closing;
            _feedback = JumpingJacksFeedback.goodForm;
          }
        } else {
          _clearPendingTransition();
          _feedback = JumpingJacksFeedback.goodForm;
        }

      case JumpingJacksPhase.closing:
        if (isFullClosed) {
          if (_confirmTransition(JumpingJacksPhase.closed)) {
            _completeRep(now);
          }
        } else if (isFullOpen) {
          // Re-opened before closing completely.
          if (_confirmTransition(JumpingJacksPhase.open)) {
            _phase = JumpingJacksPhase.open;
            _feedback = JumpingJacksFeedback.goodForm;
          }
        } else {
          _clearPendingTransition();
          _feedback = JumpingJacksFeedback.goodForm;
        }
    }

    return snapshot;
  }

  /// Convenience update taking a raw [JumpingJacksSignals] object.
  JumpingJacksSnapshot updateFromSignals(
    JumpingJacksSignals? signals, {
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    if (signals == null) {
      return update(
        armsOpen: null,
        armsClosed: null,
        ankleSpreadRatio: null,
        isInPosition: isInPosition,
        timestamp: timestamp,
      );
    }
    return update(
      armsOpen: signals.armsOpen,
      armsClosed: signals.armsClosed,
      ankleSpreadRatio: signals.ankleSpreadRatio,
      isInPosition: isInPosition,
      timestamp: timestamp,
    );
  }

  /// Resets rep count, phase, feedback, and debounce state.
  void reset() {
    _repCount = 0;
    _phase = JumpingJacksPhase.closed;
    _feedback = JumpingJacksFeedback.ready;
    _isTracking = false;
    _lastAnkleRatio = null;
    _lastArmsUp = null;
    _lastLegsWide = null;
    _repStartedAt = null;
    _clearPendingTransition();
  }

  void _completeRep(DateTime now) {
    _phase = JumpingJacksPhase.closed;
    final startedAt = _repStartedAt;
    _repStartedAt = null;
    final elapsedOk =
        minRepDuration == Duration.zero ||
        startedAt == null ||
        now.difference(startedAt) >= minRepDuration;
    if (elapsedOk) {
      _repCount++;
      _feedback = JumpingJacksFeedback.repCounted;
    } else {
      _feedback = JumpingJacksFeedback.ready;
    }
  }

  bool _confirmTransition(JumpingJacksPhase target) {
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
