import '../../../pose/domain/entities/body_side.dart';

/// Setup lifecycle phase before live lunges rep counting starts.
enum LungesSetupPhase { checkingForm, readyCountdown, counting }

/// Result for a single form check item in the lunges setup checklist.
class LungesCheckStatus {
  const LungesCheckStatus({
    required this.label,
    required this.passed,
    this.cue,
  });

  final String label;
  final bool passed;

  /// Coaching cue when [passed] is `false`, or `null` when passing.
  final String? cue;
}

/// Complete form-check evaluation returned by `LungesFormChecker`.
class LungesFormCheckResult {
  const LungesFormCheckResult({
    required this.bodyInFrame,
    required this.torsoUpright,
    required this.kneeOverAnkle,
    required this.backKneeDown,
    this.frontKneeAngle,
    this.backKneeAngle,
    this.torsoLeanDegrees,
    this.kneeOverAnkleRatio,
    this.frontSide,
    this.facingRight,
  });

  final LungesCheckStatus bodyInFrame;
  final LungesCheckStatus torsoUpright;
  final LungesCheckStatus kneeOverAnkle;
  final LungesCheckStatus backKneeDown;

  final double? frontKneeAngle;
  final double? backKneeAngle;

  /// Torso lean angle from vertical in `[0°, 90°]` (`0°` = straight upright).
  final double? torsoLeanDegrees;

  /// Signed `(knee.x - ankle.x) * facingSign / shinLength`.
  /// Positive values mean the front knee extends forward past the ankle.
  final double? kneeOverAnkleRatio;

  /// Leg selected as the better-visible front leg.
  final BodySide? frontSide;

  /// True if the athlete faces right in frame; null if unknown.
  final bool? facingRight;

  /// All four checks in display order.
  List<LungesCheckStatus> get checks => [
    bodyInFrame,
    torsoUpright,
    kneeOverAnkle,
    backKneeDown,
  ];

  bool get allPassed =>
      bodyInFrame.passed &&
      torsoUpright.passed &&
      kneeOverAnkle.passed &&
      backKneeDown.passed;

  /// First failing cue in guidance priority order
  /// (`bodyInFrame` -> `torsoUpright` -> `kneeOverAnkle` -> `backKneeDown`).
  String? get firstFailingCue {
    if (!bodyInFrame.passed) return bodyInFrame.cue;
    if (!torsoUpright.passed) return torsoUpright.cue;
    if (!kneeOverAnkle.passed) return kneeOverAnkle.cue;
    if (!backKneeDown.passed) return backKneeDown.cue;
    return null;
  }
}

/// One-shot voice event emitted by `LungesSetupFlow`.
enum LungesSetupVoiceEvent { startCountdown, cancelCountdown }
