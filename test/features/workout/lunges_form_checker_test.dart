import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/lunges_form_check.dart';
import 'package:form_ai/features/workout/domain/entities/lunges_state.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/lunges_form_checker.dart';
import 'package:form_ai/features/workout/domain/usecases/lunges_setup_flow.dart';
import 'package:form_ai/features/workout/domain/usecases/voice_coaching_policy.dart';

PoseLandmarkPoint _pt(
  PoseJoint joint,
  double x,
  double y, {
  double likelihood = 0.92,
}) {
  return PoseLandmarkPoint(
    joint: joint,
    x: x,
    y: y,
    z: 0,
    likelihood: likelihood,
  );
}

/// Builds a side-view lunge pose.
///
/// Coordinate system: `+y` is downward, torso length = 150px, shin length = 120px.
PoseDetectionResult _buildLungePose({
  required bool facingRight,
  double shoulderOffsetX = 0,
  double frontKneeOffsetX = 0,
  bool backKneeBent = true,
  bool includeBackLeg = true,
  bool horizontalBody = false,
  double shoulderWidth = 0,
  double confidence = 0.92,
  double backConfidence = 0.85,
}) {
  final sign = facingRight ? 1.0 : -1.0;

  if (horizontalBody) {
    return PoseDetectionResult(
      landmarks: {
        PoseJoint.leftShoulder: _pt(
          PoseJoint.leftShoulder,
          100,
          300,
          likelihood: confidence,
        ),
        PoseJoint.leftHip: _pt(
          PoseJoint.leftHip,
          250,
          300,
          likelihood: confidence,
        ),
        PoseJoint.leftKnee: _pt(
          PoseJoint.leftKnee,
          370,
          300,
          likelihood: confidence,
        ),
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          490,
          300,
          likelihood: confidence,
        ),
        PoseJoint.rightHip: _pt(
          PoseJoint.rightHip,
          250,
          310,
          likelihood: backConfidence,
        ),
        PoseJoint.rightKnee: _pt(
          PoseJoint.rightKnee,
          360,
          350,
          likelihood: backConfidence,
        ),
        PoseJoint.rightAnkle: _pt(
          PoseJoint.rightAnkle,
          470,
          350,
          likelihood: backConfidence,
        ),
      },
      imageWidth: 480,
      imageHeight: 640,
      rotationDegrees: 90,
      isMirrored: false,
      swapDimensionsForRotation: true,
    );
  }

  const hipX = 240.0;
  const hipY = 300.0;
  final shoulderX = hipX + shoulderOffsetX * sign;
  const shoulderY = 150.0;

  // Front leg (left): knee forward of hip, ankle directly under knee (+offset).
  final frontKneeX = hipX + 100 * sign + frontKneeOffsetX * sign;
  const frontKneeY = 340.0;
  final frontAnkleX = hipX + 100 * sign;
  const frontAnkleY = 460.0;
  final frontFootX = frontAnkleX + 35 * sign;
  const frontFootY = 465.0;

  // Back leg (right): either bent downward (angle ~95°) or locked straight (~180°).
  final backKneeX = backKneeBent ? hipX - 20 * sign : hipX - 50 * sign;
  final backKneeY = backKneeBent ? 430.0 : 380.0;
  final backAnkleX = backKneeBent ? hipX - 130 * sign : hipX - 100 * sign;
  final backAnkleY = backKneeBent ? 450.0 : 460.0;

  final landmarks = <PoseJoint, PoseLandmarkPoint>{
    PoseJoint.nose: _pt(
      PoseJoint.nose,
      shoulderX + 20 * sign,
      shoulderY - 50,
      likelihood: confidence,
    ),
    PoseJoint.leftShoulder: _pt(
      PoseJoint.leftShoulder,
      shoulderX,
      shoulderY,
      likelihood: confidence,
    ),
    if (shoulderWidth > 0)
      PoseJoint.rightShoulder: _pt(
        PoseJoint.rightShoulder,
        shoulderX + shoulderWidth,
        shoulderY,
        likelihood: confidence,
      ),
    PoseJoint.leftHip: _pt(
      PoseJoint.leftHip,
      hipX,
      hipY,
      likelihood: confidence,
    ),
    PoseJoint.leftKnee: _pt(
      PoseJoint.leftKnee,
      frontKneeX,
      frontKneeY,
      likelihood: confidence,
    ),
    PoseJoint.leftAnkle: _pt(
      PoseJoint.leftAnkle,
      frontAnkleX,
      frontAnkleY,
      likelihood: confidence,
    ),
    PoseJoint.leftFootIndex: _pt(
      PoseJoint.leftFootIndex,
      frontFootX,
      frontFootY,
      likelihood: confidence,
    ),
    if (includeBackLeg) ...{
      PoseJoint.rightHip: _pt(
        PoseJoint.rightHip,
        hipX,
        hipY,
        likelihood: backConfidence,
      ),
      PoseJoint.rightKnee: _pt(
        PoseJoint.rightKnee,
        backKneeX,
        backKneeY,
        likelihood: backConfidence,
      ),
      PoseJoint.rightAnkle: _pt(
        PoseJoint.rightAnkle,
        backAnkleX,
        backAnkleY,
        likelihood: backConfidence,
      ),
    },
  };

  return PoseDetectionResult(
    landmarks: landmarks,
    imageWidth: 480,
    imageHeight: 640,
    rotationDegrees: 90,
    isMirrored: false,
    swapDimensionsForRotation: true,
  );
}

class _SpyVoiceCoach implements VoiceCoach {
  final List<String> spoken = [];
  int stopCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  Future<void> stop() async => stopCalls++;

  @override
  Future<void> dispose() async {}
}

void main() {
  group('LungesFormChecker', () {
    test('passes all four checks for good side-view lunge facing right and left', () {
      for (final facingRight in [true, false]) {
        final checker = LungesFormChecker();
        final result = checker.check(_buildLungePose(facingRight: facingRight));

        expect(result.allPassed, isTrue, reason: 'facingRight=$facingRight');
        expect(result.facingRight, facingRight);
        expect(result.firstFailingCue, isNull);
        expect(result.bodyInFrame.passed, isTrue);
        expect(result.torsoUpright.passed, isTrue);
        expect(result.kneeOverAnkle.passed, isTrue);
        expect(result.backKneeDown.passed, isTrue);
      }
    });

    test('fails bodyInFrame for missing or low-confidence landmarks', () {
      final checker = LungesFormChecker();

      final empty = checker.check(null);
      expect(empty.allPassed, isFalse);
      expect(empty.bodyInFrame.cue, 'Step into frame');

      final lowConf = checker.check(
        _buildLungePose(facingRight: true, confidence: 0.40),
      );
      expect(lowConf.allPassed, isFalse);
      expect(lowConf.bodyInFrame.cue, 'Step into frame');
    });

    test('fails bodyInFrame when body is horizontal or facing camera front-on', () {
      final horizontalChecker = LungesFormChecker();
      final horizontal = horizontalChecker.check(
        _buildLungePose(facingRight: true, horizontalBody: true),
      );
      expect(horizontal.bodyInFrame.passed, isFalse);
      expect(horizontal.bodyInFrame.cue, 'Stand tall in side view');

      final frontOnChecker = LungesFormChecker();
      // 120px shoulder width / 150px torso = 0.80 (> 0.65) -> front-on view.
      final frontOn = frontOnChecker.check(
        _buildLungePose(facingRight: true, shoulderWidth: 120),
      );
      expect(frontOn.bodyInFrame.passed, isFalse);
      expect(frontOn.bodyInFrame.cue, 'Turn sideways to camera');
    });

    test('fails torsoUpright when leaning too far forward', () {
      final checker = LungesFormChecker();
      // 90px forward lean on 150px torso = atan2(90,150) ≈ 31° (> 25°).
      final result = checker.check(
        _buildLungePose(facingRight: true, shoulderOffsetX: 90),
      );

      expect(result.torsoUpright.passed, isFalse);
      expect(result.torsoUpright.cue, 'Keep your torso upright');
      expect(result.firstFailingCue, 'Keep your torso upright');
    });

    test('fails kneeOverAnkle when front knee drifts far past toes in both directions', () {
      for (final facingRight in [true, false]) {
        final checker = LungesFormChecker();
        // +65px forward on 120px shin ≈ 0.54 (> 0.35).
        final result = checker.check(
          _buildLungePose(facingRight: facingRight, frontKneeOffsetX: 65),
        );

        expect(result.kneeOverAnkle.passed, isFalse);
        expect(result.kneeOverAnkle.cue, 'Keep knee over ankle');
      }
    });

    test('fails backKneeDown when back leg is straight or missing', () {
      final straightChecker = LungesFormChecker();
      final straight = straightChecker.check(
        _buildLungePose(facingRight: true, backKneeBent: false),
      );
      expect(straight.backKneeDown.passed, isFalse);
      expect(straight.backKneeDown.cue, 'Lower your back knee');

      final missingChecker = LungesFormChecker();
      final missing = missingChecker.check(
        _buildLungePose(facingRight: true, includeBackLeg: false),
      );
      expect(missing.backKneeDown.passed, isFalse);
      expect(missing.backKneeDown.cue, 'Step into frame');
    });
  });

  group('LungesSetupFlow', () {
    final checker = LungesFormChecker();
    final goodResult = checker.check(_buildLungePose(facingRight: true));
    final badResult = LungesFormChecker().check(
      _buildLungePose(facingRight: true, backKneeBent: false),
    );

    test('holds 2s -> 3..2..1 countdown -> counting, and cancels on form break', () {
      final flow = LungesSetupFlow();
      final t0 = DateTime(2026, 12, 26, 12, 0);

      expect(
        flow.update(badResult, now: t0).phase,
        LungesSetupPhase.checkingForm,
      );

      // Start holding good form at t+1s.
      final holdStart = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 1)),
      );
      expect(holdStart.phase, LungesSetupPhase.checkingForm);
      expect(holdStart.holdProgress, 0.0);

      // 1s into hold -> 50% progress.
      final holdMid = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(holdMid.phase, LungesSetupPhase.checkingForm);
      expect(holdMid.holdProgress, closeTo(0.5, 0.01));

      // Form breaks before 2s -> resets hold progress.
      final broken = flow.update(
        badResult,
        now: t0.add(const Duration(milliseconds: 2500)),
      );
      expect(broken.phase, LungesSetupPhase.checkingForm);
      expect(broken.holdProgress, 0.0);

      // Hold continuously for full 2s -> enters countdown.
      flow.update(goodResult, now: t0.add(const Duration(seconds: 3)));
      final cdStart = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 5)),
      );
      expect(cdStart.phase, LungesSetupPhase.readyCountdown);
      expect(cdStart.countdownSeconds, 3);
      expect(cdStart.voiceEvent, LungesSetupVoiceEvent.startCountdown);

      // Form breaks mid-countdown -> cancels back to checkingForm.
      final cancelled = flow.update(
        badResult,
        now: t0.add(const Duration(milliseconds: 5600)),
      );
      expect(cancelled.phase, LungesSetupPhase.checkingForm);
      expect(cancelled.voiceEvent, LungesSetupVoiceEvent.cancelCountdown);

      // Hold again for 2s + 3s countdown -> enters counting.
      flow.update(goodResult, now: t0.add(const Duration(seconds: 6)));
      final cd2 = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 8)),
      );
      expect(cd2.phase, LungesSetupPhase.readyCountdown);

      final counting = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 11)),
      );
      expect(counting.phase, LungesSetupPhase.counting);
    });
  });

  group('VoiceCoachingPolicy lunges cues', () {
    test('speaks first failing cue with cooldown, countdown, and rep count', () async {
      final coach = _SpyVoiceCoach();
      final policy = VoiceCoachingPolicy(
        coach: coach,
        cueCooldown: const Duration(seconds: 4),
      );
      final t0 = DateTime(2026, 12, 26, 12, 0);

      const failingTorso = LungesFormCheckResult(
        bodyInFrame: LungesCheckStatus(
          label: 'Full body (side view)',
          passed: true,
        ),
        torsoUpright: LungesCheckStatus(
          label: 'Torso upright',
          passed: false,
          cue: 'Keep your torso upright',
        ),
        kneeOverAnkle: LungesCheckStatus(
          label: 'Front knee over ankle',
          passed: false,
          cue: 'Keep knee over ankle',
        ),
        backKneeDown: LungesCheckStatus(
          label: 'Back knee going down',
          passed: true,
        ),
      );

      // First failing cue spoken once.
      await policy.handleLunges(
        const LungesSnapshot(
          repCount: 0,
          phase: LungesPhase.standing,
          feedback: LungesFeedback.ready,
          isTracking: true,
          setupPhase: LungesSetupPhase.checkingForm,
          formCheck: failingTorso,
        ),
        now: t0,
      );
      // Same cue repeated immediately -> suppressed.
      await policy.handleLunges(
        const LungesSnapshot(
          repCount: 0,
          phase: LungesPhase.standing,
          feedback: LungesFeedback.ready,
          isTracking: true,
          setupPhase: LungesSetupPhase.checkingForm,
          formCheck: failingTorso,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );

      // Countdown start phrase.
      await policy.handleLunges(
        const LungesSnapshot(
          repCount: 0,
          phase: LungesPhase.standing,
          feedback: LungesFeedback.ready,
          isTracking: true,
          setupPhase: LungesSetupPhase.readyCountdown,
          voiceEvent: LungesSetupVoiceEvent.startCountdown,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );

      // Rep counted after "go".
      await policy.handleLunges(
        const LungesSnapshot(
          repCount: 1,
          phase: LungesPhase.standing,
          feedback: LungesFeedback.repCounted,
          isTracking: true,
          setupPhase: LungesSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 9)),
      );

      // Half-rep rejection cue.
      await policy.handleLunges(
        const LungesSnapshot(
          repCount: 1,
          phase: LungesPhase.standing,
          feedback: LungesFeedback.goDeeper,
          isTracking: true,
          setupPhase: LungesSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 12)),
      );

      expect(coach.spoken, [
        'Keep your torso upright',
        'Perfect form. Starting in 3, 2, 1, go',
        'One',
        'Go deeper',
      ]);
    });
  });
}
