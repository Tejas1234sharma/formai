import '../entities/plank_state.dart';

/// Pure-Dart plank form tracker and hold timer.
///
/// Follows `docs/PLAN.md`:
/// - Good form: hip alignment deviation `< 10°` from a straight `180°`
///   shoulder–hip–ankle line (`angle > 170°`).
/// - Timer runs **only** while alignment stays valid and pauses immediately
///   when hips rise too high, sag too low, tracking is lost, or body posture
///   is not horizontal.
class PlankTracker {
  PlankTracker({
    this.maxGoodDeviationDegrees = 10.0,
    this.breakDeviationDegrees = 13.0,
    this.confirmationFrames = 2,
  }) : assert(confirmationFrames >= 1, 'confirmationFrames must be >= 1'),
       assert(
         maxGoodDeviationDegrees > 0 &&
             breakDeviationDegrees >= maxGoodDeviationDegrees,
         'breakDeviationDegrees must be >= maxGoodDeviationDegrees > 0',
       );

  /// Maximum allowed deviation from `180°` to enter good form (`< 10°`).
  final double maxGoodDeviationDegrees;

  /// Deviation at which good form breaks (hysteresis prevents flicker).
  final double breakDeviationDegrees;

  /// Consecutive frames required to confirm a form-state transition.
  final int confirmationFrames;

  Duration _elapsed = Duration.zero;
  bool _isRunning = false;
  PlankFeedback _feedback = PlankFeedback.ready;
  double? _lastAngle;
  double? _lastDeviation;
  DateTime? _lastTickAt;

  PlankFeedback? _pendingFeedback;
  int _pendingCount = 0;

  /// Current immutable tracker snapshot.
  PlankSnapshot get snapshot => PlankSnapshot(
    elapsed: _elapsed,
    isRunning: _isRunning,
    feedback: _feedback,
    alignmentAngle: _lastAngle,
    deviationDegrees: _lastDeviation,
  );

  /// Processes a single alignment measurement.
  ///
  /// - Passing [isInPosition] as `false` (e.g. standing upright) pauses the
  ///   timer without resetting [elapsed].
  /// - Passing `null` [alignmentAngle] (person out of frame / occluded) pauses
  ///   the timer without resetting [elapsed].
  PlankSnapshot update({
    required double? alignmentAngle,
    PlankHipDirection direction = PlankHipDirection.aligned,
    bool isInPosition = true,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();

    if (!isInPosition) {
      _pause();
      _feedback = PlankFeedback.notInPosition;
      _lastAngle = null;
      _lastDeviation = null;
      _clearPending();
      return snapshot;
    }

    if (alignmentAngle == null || !alignmentAngle.isFinite) {
      _pause();
      _feedback = PlankFeedback.noPerson;
      _clearPending();
      return snapshot;
    }

    final clampedAngle = alignmentAngle.clamp(0.0, 180.0);
    final deviation = (180.0 - clampedAngle).clamp(0.0, 180.0);
    _lastAngle = clampedAngle;
    _lastDeviation = deviation;

    final candidate = _classifyFeedback(deviation, direction);

    if (candidate == _feedback) {
      _clearPending();
      if (_isRunning) {
        _advanceTimer(now);
      }
      return snapshot;
    }

    if (_confirmTransition(candidate)) {
      if (candidate == PlankFeedback.goodForm) {
        _feedback = PlankFeedback.goodForm;
        _isRunning = true;
        _lastTickAt = now;
      } else {
        _pause();
        _feedback = candidate;
      }
    } else if (_isRunning) {
      // Keep ticking smoothly during debounce before a break is confirmed.
      _advanceTimer(now);
    }

    return snapshot;
  }

  /// Resets elapsed hold time, timer status, feedback, and debounce state.
  void reset() {
    _elapsed = Duration.zero;
    _isRunning = false;
    _feedback = PlankFeedback.ready;
    _lastAngle = null;
    _lastDeviation = null;
    _lastTickAt = null;
    _clearPending();
  }

  PlankFeedback _classifyFeedback(
    double deviation,
    PlankHipDirection direction,
  ) {
    final isCurrentlyGood = _feedback == PlankFeedback.goodForm;
    final threshold = isCurrentlyGood
        ? breakDeviationDegrees
        : maxGoodDeviationDegrees;

    if (deviation < threshold) {
      return PlankFeedback.goodForm;
    }

    return switch (direction) {
      PlankHipDirection.hipsTooHigh => PlankFeedback.hipsTooHigh,
      PlankHipDirection.hipsTooLow ||
      PlankHipDirection.aligned => PlankFeedback.hipsTooLow,
    };
  }

  void _advanceTimer(DateTime now) {
    final previous = _lastTickAt;
    if (previous != null && now.isAfter(previous)) {
      _elapsed += now.difference(previous);
    }
    _lastTickAt = now;
  }

  void _pause() {
    _isRunning = false;
    _lastTickAt = null;
  }

  bool _confirmTransition(PlankFeedback target) {
    if (_pendingFeedback == target) {
      _pendingCount++;
    } else {
      _pendingFeedback = target;
      _pendingCount = 1;
    }

    if (_pendingCount >= confirmationFrames) {
      _clearPending();
      return true;
    }
    return false;
  }

  void _clearPending() {
    _pendingFeedback = null;
    _pendingCount = 0;
  }
}
