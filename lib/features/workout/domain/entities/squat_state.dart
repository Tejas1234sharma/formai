/// Lifecycle phase of a single squat repetition.
enum SquatPhase {
  standing,
  descending,
  bottom,
  ascending;

  /// Human-readable label shown in the live workout HUD.
  String get label => switch (this) {
    SquatPhase.standing => 'Standing',
    SquatPhase.descending => 'Descending',
    SquatPhase.bottom => 'Bottom',
    SquatPhase.ascending => 'Ascending',
  };
}

/// Real-time cue label produced by the squat state machine.
enum SquatFeedback {
  ready,
  goDeeper,
  goodDepth,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    SquatFeedback.ready => 'Ready',
    SquatFeedback.goDeeper => 'Go deeper',
    SquatFeedback.goodDepth => 'Good depth',
    SquatFeedback.repCounted => 'Rep counted!',
    SquatFeedback.noPerson => 'Step into frame',
    SquatFeedback.notInPosition => 'Stand in full view',
  };
}

/// Immutable snapshot of the squat rep counter state after each update.
class SquatSnapshot {
  const SquatSnapshot({
    required this.repCount,
    required this.phase,
    required this.feedback,
    required this.isTracking,
    this.kneeAngle,
  });

  final int repCount;
  final SquatPhase phase;
  final SquatFeedback feedback;
  final bool isTracking;
  final double? kneeAngle;
}
