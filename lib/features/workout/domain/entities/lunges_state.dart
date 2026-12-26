import '../../../pose/domain/entities/body_side.dart';
import 'lunges_form_check.dart';

/// Lifecycle phase of a single lunge repetition.
enum LungesPhase {
  standing,
  descending,
  bottom,
  ascending;

  /// Human-readable label shown in the live workout HUD.
  String get label => switch (this) {
    LungesPhase.standing => 'Standing',
    LungesPhase.descending => 'Descending',
    LungesPhase.bottom => 'Bottom',
    LungesPhase.ascending => 'Ascending',
  };
}

/// Real-time cue label produced by the lunges state machine.
enum LungesFeedback {
  ready,
  goDeeper,
  goodDepth,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    LungesFeedback.ready => 'Ready',
    LungesFeedback.goDeeper => 'Go deeper',
    LungesFeedback.goodDepth => 'Good depth',
    LungesFeedback.repCounted => 'Rep counted!',
    LungesFeedback.noPerson => 'Step into frame',
    LungesFeedback.notInPosition => 'Stand in full view',
  };
}

/// Immutable snapshot of the lunges rep counter state after each update.
class LungesSnapshot {
  const LungesSnapshot({
    required this.repCount,
    required this.phase,
    required this.feedback,
    required this.isTracking,
    this.frontKneeAngle,
    this.activeSide,
    this.setupPhase = LungesSetupPhase.counting,
    this.formCheck,
    this.holdProgress = 0.0,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final int repCount;
  final LungesPhase phase;
  final LungesFeedback feedback;
  final bool isTracking;
  final double? frontKneeAngle;
  final BodySide? activeSide;
  final LungesSetupPhase setupPhase;
  final LungesFormCheckResult? formCheck;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice trigger emitted on this frame, if any.
  final LungesSetupVoiceEvent? voiceEvent;
}
