/// Setup lifecycle phase before live jumping jacks rep counting starts.
enum JumpingJacksSetupPhase { checkingForm, readyCountdown, counting }

/// Result for a single form check item in the jumping jacks setup checklist.
class JumpingJacksCheckStatus {
  const JumpingJacksCheckStatus({
    required this.label,
    required this.passed,
    this.cue,
  });

  final String label;
  final bool passed;

  /// Coaching cue when [passed] is `false`, or `null` when passing.
  final String? cue;
}

/// Complete form-check evaluation returned by `JumpingJacksFormChecker`.
class JumpingJacksFormCheckResult {
  const JumpingJacksFormCheckResult({
    required this.bodyInFrame,
    required this.limbsVisible,
    required this.enoughSpace,
    this.shoulderWidthRatio,
    this.minSideMarginRatio,
  });

  final JumpingJacksCheckStatus bodyInFrame;
  final JumpingJacksCheckStatus limbsVisible;
  final JumpingJacksCheckStatus enoughSpace;

  /// Shoulder width divided by torso length (larger in front view).
  final double? shoulderWidthRatio;

  /// Smallest horizontal distance from body sides to frame edges / frame width.
  final double? minSideMarginRatio;

  /// All three checks in display order.
  List<JumpingJacksCheckStatus> get checks => [
    bodyInFrame,
    limbsVisible,
    enoughSpace,
  ];

  bool get allPassed =>
      bodyInFrame.passed && limbsVisible.passed && enoughSpace.passed;

  /// First failing cue in guidance priority order
  /// (`bodyInFrame` -> `limbsVisible` -> `enoughSpace`).
  String? get firstFailingCue {
    if (!bodyInFrame.passed) return bodyInFrame.cue;
    if (!limbsVisible.passed) return limbsVisible.cue;
    if (!enoughSpace.passed) return enoughSpace.cue;
    return null;
  }
}

/// One-shot voice event emitted by `JumpingJacksSetupFlow`.
enum JumpingJacksSetupVoiceEvent { startCountdown, cancelCountdown }
