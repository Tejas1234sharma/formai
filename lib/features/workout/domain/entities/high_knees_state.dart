import '../../../pose/domain/entities/body_side.dart';
import 'high_knees_form_check.dart';

/// Per-leg vertical state during high knees.
enum HighKneesLegPhase { down, raising, up }

/// Real-time cue label produced by the high knees state machine.
enum HighKneesFeedback {
  ready,
  kneesHigher,
  goodForm,
  repCounted,
  noPerson,
  notInPosition;

  /// Short user-facing status label.
  String get label => switch (this) {
    HighKneesFeedback.ready => 'Ready',
    HighKneesFeedback.kneesHigher => 'Knees higher',
    HighKneesFeedback.goodForm => 'Good height',
    HighKneesFeedback.repCounted => 'Rep counted!',
    HighKneesFeedback.noPerson => 'Step into frame',
    HighKneesFeedback.notInPosition => 'Stand straight in view',
  };
}

/// Immutable snapshot of the high knees counter state after each update.
class HighKneesSnapshot {
  const HighKneesSnapshot({
    required this.repCount,
    required this.leftPhase,
    required this.rightPhase,
    required this.feedback,
    required this.isTracking,
    this.lastLeg,
    this.leftLiftRatio,
    this.rightLiftRatio,
    this.setupPhase = HighKneesSetupPhase.counting,
    this.formCheck,
    this.holdProgress = 0.0,
    this.countdownSeconds,
    this.voiceEvent,
  });

  /// Total alternating knee raises counted (left up = 1, right up = 2, ...).
  final int repCount;
  final HighKneesLegPhase leftPhase;
  final HighKneesLegPhase rightPhase;
  final BodySide? lastLeg;
  final HighKneesFeedback feedback;
  final bool isTracking;

  /// `(hip.y - knee.y) / torsoLength` (`>= 0.0` means knee at/above hip).
  final double? leftLiftRatio;
  final double? rightLiftRatio;
  final HighKneesSetupPhase setupPhase;
  final HighKneesFormCheckResult? formCheck;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice trigger emitted on this frame, if any.
  final HighKneesSetupVoiceEvent? voiceEvent;
}
