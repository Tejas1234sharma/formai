/// Setup lifecycle phase before live push-up rep counting starts.
enum PushUpSetupPhase { checkingForm, readyCountdown, counting }

/// Result for a single form check item in the push-up setup checklist.
class PushUpCheckStatus {
  const PushUpCheckStatus({
    required this.label,
    required this.passed,
    this.cue,
  });

  final String label;
  final bool passed;

  /// Coaching cue when [passed] is `false`, or `null` when passing.
  final String? cue;
}

/// Complete form-check evaluation returned by `PushUpFormChecker`.
class PushUpFormCheckResult {
  const PushUpFormCheckResult({
    required this.armsStraight,
    required this.handsUnderShoulders,
    required this.backStraight,
    required this.bodyInFrame,
    this.elbowAngle,
    this.backAngle,
    this.wristOffsetRatio,
    this.facingRight,
  });

  final PushUpCheckStatus armsStraight;
  final PushUpCheckStatus handsUnderShoulders;
  final PushUpCheckStatus backStraight;
  final PushUpCheckStatus bodyInFrame;

  final double? elbowAngle;
  final double? backAngle;

  /// Signed `(wrist.x - shoulder.x) * facingSign / torsoLength`.
  final double? wristOffsetRatio;

  /// True if the head is to the right of the hip in frame; null if unknown.
  final bool? facingRight;

  /// All four checks in display order.
  List<PushUpCheckStatus> get checks => [
    armsStraight,
    handsUnderShoulders,
    backStraight,
    bodyInFrame,
  ];

  bool get allPassed =>
      bodyInFrame.passed &&
      armsStraight.passed &&
      handsUnderShoulders.passed &&
      backStraight.passed;

  /// First failing cue in guidance priority order (frame -> arms -> hands -> back).
  String? get firstFailingCue {
    if (!bodyInFrame.passed) return bodyInFrame.cue;
    if (!armsStraight.passed) return armsStraight.cue;
    if (!handsUnderShoulders.passed) return handsUnderShoulders.cue;
    if (!backStraight.passed) return backStraight.cue;
    return null;
  }
}

/// One-shot voice event emitted by `PushUpSetupFlow`.
enum PushUpSetupVoiceEvent { startCountdown, keepBackStraight, cancelCountdown }
