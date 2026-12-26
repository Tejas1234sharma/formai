/// Setup lifecycle phase before live mountain climbers counting starts.
enum MountainClimbersSetupPhase { checkingForm, readyCountdown, counting }

/// Result for a single form check item in the mountain climbers checklist.
class MountainClimbersCheckStatus {
  const MountainClimbersCheckStatus({
    required this.label,
    required this.passed,
    this.cue,
  });

  final String label;
  final bool passed;

  /// Coaching cue when [passed] is `false`, or `null` when passing.
  final String? cue;
}

/// Complete form-check evaluation returned by `MountainClimbersFormChecker`.
class MountainClimbersFormCheckResult {
  const MountainClimbersFormCheckResult({
    required this.bodyInFrame,
    required this.shouldersAboveWrists,
    required this.bodyStraight,
    this.backAngle,
    this.wristOffsetRatio,
  });

  final MountainClimbersCheckStatus bodyInFrame;
  final MountainClimbersCheckStatus shouldersAboveWrists;
  final MountainClimbersCheckStatus bodyStraight;

  /// Shoulder–hip–ankle alignment angle in degrees.
  final double? backAngle;

  /// Normalized horizontal distance `|wrist.x - shoulder.x| / torsoLength`.
  final double? wristOffsetRatio;

  /// All three checks in display order.
  List<MountainClimbersCheckStatus> get checks => [
    bodyInFrame,
    shouldersAboveWrists,
    bodyStraight,
  ];

  bool get allPassed =>
      bodyInFrame.passed && shouldersAboveWrists.passed && bodyStraight.passed;

  /// First failing cue in guidance priority order
  /// (`bodyInFrame` -> `shouldersAboveWrists` -> `bodyStraight`).
  String? get firstFailingCue {
    if (!bodyInFrame.passed) return bodyInFrame.cue;
    if (!shouldersAboveWrists.passed) return shouldersAboveWrists.cue;
    if (!bodyStraight.passed) return bodyStraight.cue;
    return null;
  }
}

/// One-shot voice event emitted by `MountainClimbersSetupFlow`.
enum MountainClimbersSetupVoiceEvent { startCountdown, cancelCountdown }
