import 'jumping_jacks_form_check.dart';

/// Lifecycle phase of a single jumping jack repetition.
enum JumpingJacksPhase {
  closed,
  opening,
  open,
  closing;

  /// Human-readable label shown in the live workout HUD.
  String get label => switch (this) {
    JumpingJacksPhase.closed => 'Closed',
    JumpingJacksPhase.opening => 'Opening',
    JumpingJacksPhase.open => 'Open',
    JumpingJacksPhase.closing => 'Closing',
  };
}

/// Real-time cue label produced by the jumping jacks state machine.
enum JumpingJacksFeedback {
  ready,
  armsUpLegsOut,
  goodForm,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    JumpingJacksFeedback.ready => 'Ready',
    JumpingJacksFeedback.armsUpLegsOut => 'Arms up, legs out together',
    JumpingJacksFeedback.goodForm => 'Good form',
    JumpingJacksFeedback.repCounted => 'Rep counted!',
    JumpingJacksFeedback.noPerson => 'Step into frame',
    JumpingJacksFeedback.notInPosition => 'Stand facing camera',
  };
}

/// Immutable snapshot of the jumping jacks rep counter state after each update.
class JumpingJacksSnapshot {
  const JumpingJacksSnapshot({
    required this.repCount,
    required this.phase,
    required this.feedback,
    required this.isTracking,
    this.ankleSpreadRatio,
    this.armsUp,
    this.legsWide,
    this.setupPhase = JumpingJacksSetupPhase.counting,
    this.formCheck,
    this.holdProgress = 0.0,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final int repCount;
  final JumpingJacksPhase phase;
  final JumpingJacksFeedback feedback;
  final bool isTracking;

  /// `ankleDistance / shoulderWidth` (open > 1.5x, closed < 0.8x).
  final double? ankleSpreadRatio;
  final bool? armsUp;
  final bool? legsWide;
  final JumpingJacksSetupPhase setupPhase;
  final JumpingJacksFormCheckResult? formCheck;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice trigger emitted on this frame, if any.
  final JumpingJacksSetupVoiceEvent? voiceEvent;
}
