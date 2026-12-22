import 'push_up_form_check.dart';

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
  notInPosition,
  lowConfidence;

  /// Short user-facing status label.
  String get label => switch (this) {
    PushUpFeedback.ready => 'Ready',
    PushUpFeedback.goLower => 'Go lower',
    PushUpFeedback.goodDepth => 'Good depth',
    PushUpFeedback.repCounted => 'Rep counted!',
    PushUpFeedback.noPerson => 'Step into frame',
    PushUpFeedback.notInPosition => 'Get into push-up position',
    PushUpFeedback.lowConfidence => 'Move closer / side view',
  };
}

/// Summary of a completed, rejected, or cancelled push-up rep attempt.
class PushUpAttemptLog {
  const PushUpAttemptLog({
    required this.attemptNumber,
    required this.counted,
    required this.reason,
    required this.minElbowAngle,
    required this.maxElbowAngle,
    required this.duration,
  });

  final int attemptNumber;
  final bool counted;

  /// One of: `'counted'`, `'halfRep'`, `'tooFast'`, `'cancelled'`.
  final String reason;
  final double? minElbowAngle;
  final double? maxElbowAngle;
  final Duration duration;
}

/// Live arm/posture metrics shown in the toggleable `/pose` debug overlay.
class PushUpDebugMetrics {
  const PushUpDebugMetrics({
    this.leftElbowAngle,
    this.rightElbowAngle,
    this.activeSide,
    this.alignmentAngle,
    this.leftShoulderConf,
    this.leftElbowConf,
    this.leftWristConf,
    this.leftHipConf,
    this.rightShoulderConf,
    this.rightElbowConf,
    this.rightWristConf,
    this.rightHipConf,
    this.attemptMinElbow,
    this.attemptMaxElbow,
  });

  final double? leftElbowAngle;
  final double? rightElbowAngle;
  final String? activeSide;
  final double? alignmentAngle;

  final double? leftShoulderConf;
  final double? leftElbowConf;
  final double? leftWristConf;
  final double? leftHipConf;

  final double? rightShoulderConf;
  final double? rightElbowConf;
  final double? rightWristConf;
  final double? rightHipConf;

  final double? attemptMinElbow;
  final double? attemptMaxElbow;
}

/// Immutable snapshot of the push-up rep counter state after each update.
class PushUpSnapshot {
  const PushUpSnapshot({
    required this.repCount,
    required this.phase,
    required this.feedback,
    required this.isTracking,
    this.elbowAngle,
    this.debugMetrics,
    this.setupPhase = PushUpSetupPhase.counting,
    this.formCheck,
    this.holdProgress = 0.0,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final int repCount;
  final PushUpPhase phase;
  final PushUpFeedback feedback;
  final bool isTracking;
  final double? elbowAngle;
  final PushUpDebugMetrics? debugMetrics;

  /// Pre-counting setup state (`checkingForm`, `readyCountdown`, `counting`).
  final PushUpSetupPhase setupPhase;

  /// Latest checklist evaluation from `PushUpFormChecker`.
  final PushUpFormCheckResult? formCheck;

  /// Progress (`0.0`..`1.0`) toward the 2-second continuous form hold.
  final double holdProgress;

  /// Remaining countdown second (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice trigger emitted on this snapshot, if any.
  final PushUpSetupVoiceEvent? voiceEvent;
}
