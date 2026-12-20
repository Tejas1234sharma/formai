/// Lifecycle phase of a single push-up repetition.
enum PushUpPhase {
  up,
  descending,
  bottom,
  ascending;

  /// Human-readable label shown in the live workout HUD.
  String get label => switch (this) {
    PushUpPhase.up => 'Up',
    PushUpPhase.descending => 'Descending',
    PushUpPhase.bottom => 'Bottom',
    PushUpPhase.ascending => 'Ascending',
  };
}

/// Real-time cue label produced by the push-up state machine.
enum PushUpFeedback {
  ready,
  goLower,
  goodDepth,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    PushUpFeedback.ready => 'Ready',
    PushUpFeedback.goLower => 'Go lower',
    PushUpFeedback.goodDepth => 'Good depth',
    PushUpFeedback.repCounted => 'Rep counted!',
    PushUpFeedback.noPerson => 'Step into frame',
    PushUpFeedback.notInPosition => 'Get into push-up position',
  };
}

/// Immutable snapshot of the push-up rep counter state after each update.
class PushUpSnapshot {
  const PushUpSnapshot({
    required this.repCount,
    required this.phase,
    required this.feedback,
    required this.isTracking,
    this.elbowAngle,
  });

  final int repCount;
  final PushUpPhase phase;
  final PushUpFeedback feedback;
  final bool isTracking;
  final double? elbowAngle;
}
