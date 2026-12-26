/// Setup lifecycle phase before live high knees counting starts.
enum HighKneesSetupPhase { checkingForm, readyCountdown, counting }

/// Result for a single form check item in the high knees setup checklist.
class HighKneesCheckStatus {
  const HighKneesCheckStatus({
    required this.label,
    required this.passed,
    this.cue,
  });

  final String label;
  final bool passed;

  /// Coaching cue when [passed] is `false`, or `null` when passing.
  final String? cue;
}

/// Complete form-check evaluation returned by `HighKneesFormChecker`.
class HighKneesFormCheckResult {
  const HighKneesFormCheckResult({
    required this.bodyInFrame,
    required this.bothLegsVisible,
    required this.standingStraight,
    this.torsoLeanDegrees,
  });

  final HighKneesCheckStatus bodyInFrame;
  final HighKneesCheckStatus bothLegsVisible;
  final HighKneesCheckStatus standingStraight;

  /// Torso lean angle from vertical in `[0°, 90°]`.
  final double? torsoLeanDegrees;

  /// All three checks in display order.
  List<HighKneesCheckStatus> get checks => [
    bodyInFrame,
    bothLegsVisible,
    standingStraight,
  ];

  bool get allPassed =>
      bodyInFrame.passed && bothLegsVisible.passed && standingStraight.passed;

  /// First failing cue in guidance priority order
  /// (`bodyInFrame` -> `bothLegsVisible` -> `standingStraight`).
  String? get firstFailingCue {
    if (!bodyInFrame.passed) return bodyInFrame.cue;
    if (!bothLegsVisible.passed) return bothLegsVisible.cue;
    if (!standingStraight.passed) return standingStraight.cue;
    return null;
  }
}

/// One-shot voice event emitted by `HighKneesSetupFlow`.
enum HighKneesSetupVoiceEvent { startCountdown, cancelCountdown }
