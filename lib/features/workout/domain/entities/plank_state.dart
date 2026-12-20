/// Direction of hip misalignment relative to the shoulder–ankle line.
enum PlankHipDirection { aligned, hipsTooHigh, hipsTooLow }

/// Alignment measurement extracted from shoulder–hip–ankle landmarks.
class PlankAlignment {
  const PlankAlignment({
    required this.angleDegrees,
    required this.deviationDegrees,
    required this.direction,
  });

  /// Interior shoulder–hip–ankle angle in `[0°, 180°]` (`180°` = straight).
  final double angleDegrees;

  /// Absolute deviation from a straight `180°` line (`180.0 - angleDegrees`).
  final double deviationDegrees;

  /// Whether hips are aligned, too high (pike), or too low (sag).
  final PlankHipDirection direction;
}

/// Real-time form cue produced by the plank tracker.
enum PlankFeedback {
  ready,
  goodForm,
  hipsTooHigh,
  hipsTooLow,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    PlankFeedback.ready => 'Ready',
    PlankFeedback.goodForm => 'Good form',
    PlankFeedback.hipsTooHigh => 'Hips too high',
    PlankFeedback.hipsTooLow => 'Hips too low',
    PlankFeedback.noPerson => 'Step into frame',
    PlankFeedback.notInPosition => 'Get into plank position',
  };
}

/// Immutable snapshot of the plank tracker state after each update.
class PlankSnapshot {
  const PlankSnapshot({
    required this.elapsed,
    required this.isRunning,
    required this.feedback,
    this.alignmentAngle,
    this.deviationDegrees,
  });

  /// Total accumulated hold duration while form was valid.
  final Duration elapsed;

  /// True when the timer is actively accumulating time.
  final bool isRunning;

  /// Current form cue shown to the user.
  final PlankFeedback feedback;

  /// Most recent shoulder–hip–ankle angle in degrees, when available.
  final double? alignmentAngle;

  /// Most recent deviation from straight `180°` in degrees, when available.
  final double? deviationDegrees;
}
