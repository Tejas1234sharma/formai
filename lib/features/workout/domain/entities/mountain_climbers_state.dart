import '../../../pose/domain/entities/body_side.dart';
import 'mountain_climbers_form_check.dart';

/// Per-leg cycle state during mountain climbers.
enum MountainClimbersLegPhase { extended, driving, kneeIn }

/// Real-time cue label produced by the mountain climbers state machine.
enum MountainClimbersFeedback {
  ready,
  kneeToChest,
  goodForm,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    MountainClimbersFeedback.ready => 'Ready',
    MountainClimbersFeedback.kneeToChest => 'Knee to chest',
    MountainClimbersFeedback.goodForm => 'Good drive',
    MountainClimbersFeedback.repCounted => 'Rep counted!',
    MountainClimbersFeedback.noPerson => 'Step into frame',
    MountainClimbersFeedback.notInPosition => 'Get into plank position',
  };
}

/// Immutable snapshot of the mountain climbers counter state after each update.
class MountainClimbersSnapshot {
  const MountainClimbersSnapshot({
    required this.repCount,
    required this.leftPhase,
    required this.rightPhase,
    required this.feedback,
    required this.isTracking,
    this.lastLeg,
    this.leftKneeAngle,
    this.rightKneeAngle,
    this.setupPhase = MountainClimbersSetupPhase.counting,
    this.formCheck,
    this.holdProgress = 0.0,
    this.countdownSeconds,
    this.voiceEvent,
  });

  /// Total alternating knee drives counted (left in = 1, right in = 2, ...).
  final int repCount;
  final MountainClimbersLegPhase leftPhase;
  final MountainClimbersLegPhase rightPhase;
  final BodySide? lastLeg;
  final MountainClimbersFeedback feedback;
  final bool isTracking;
  final double? leftKneeAngle;
  final double? rightKneeAngle;
  final MountainClimbersSetupPhase setupPhase;
  final MountainClimbersFormCheckResult? formCheck;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice trigger emitted on this frame, if any.
  final MountainClimbersSetupVoiceEvent? voiceEvent;
}
