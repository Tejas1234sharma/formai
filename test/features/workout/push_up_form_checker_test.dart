import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/push_up_form_check.dart';
import 'package:form_ai/features/workout/domain/entities/push_up_state.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/push_up_form_checker.dart';
import 'package:form_ai/features/workout/domain/usecases/push_up_setup_flow.dart';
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

PoseDetectionResult _buildPose({
  required bool facingRight,
  double elbowOffsetX = 0,
  double wristOffsetX = 0,
  double hipOffsetY = 0,
  double shoulderY = 200,
  double ankleY = 200,
  double confidence = 0.92,
  bool includeAnkle = true,
  bool bentArm = false,
}) {
  // Torso length = 200px horizontally (shoulder <-> hip).
  // Facing right: shoulder at x=300, hip at x=100, ankle at x=-100.
  // Facing left:  shoulder at x=100, hip at x=300, ankle at x=500.
  final sx = facingRight ? 300.0 : 100.0;
  final hx = facingRight ? 100.0 : 300.0;
  final ax = facingRight ? -100.0 : 500.0;
  final sign = facingRight ? 1.0 : -1.0;

  final ex = bentArm ? sx + sign * 80 : sx + elbowOffsetX * sign;
  final ey = bentArm ? shoulderY + 60 : shoulderY + 70;
  final wx = bentArm ? sx : sx + wristOffsetX * sign;
  final wy = bentArm ? shoulderY + 140 : shoulderY + 140;

  final landmarks = <PoseJoint, PoseLandmarkPoint>{
    PoseJoint.leftShoulder: _pt(
      PoseJoint.leftShoulder,
      sx,
      shoulderY,
      likelihood: confidence,
    ),
    PoseJoint.leftElbow: _pt(
      PoseJoint.leftElbow,
      ex,
      ey,
      likelihood: confidence,
    ),
    PoseJoint.leftWrist: _pt(
      PoseJoint.leftWrist,
      wx,
      wy,
      likelihood: confidence,
    ),
    PoseJoint.leftHip: _pt(
      PoseJoint.leftHip,
      hx,
      shoulderY + hipOffsetY,
      likelihood: confidence,
    ),
    if (includeAnkle)
      PoseJoint.leftAnkle: _pt(
        PoseJoint.leftAnkle,
        ax,
        ankleY,
        likelihood: confidence,
      ),
  };

  return PoseDetectionResult(
    landmarks: landmarks,
    imageWidth: 720,
    imageHeight: 480,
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
  group('PushUpFormChecker', () {
    test('passes all checks for perfect form facing right and facing left', () {
      for (final facingRight in [true, false]) {
        final checker = PushUpFormChecker();
        final result = checker.check(_buildPose(facingRight: facingRight));

        expect(result.allPassed, isTrue);
        expect(result.facingRight, facingRight);
        expect(result.firstFailingCue, isNull);
        expect(result.armsStraight.passed, isTrue);
        expect(result.handsUnderShoulders.passed, isTrue);
        expect(result.backStraight.passed, isTrue);
        expect(result.bodyInFrame.passed, isTrue);
      }
    });

    test('detects bent arms and cues Straighten your arms', () {
      final checker = PushUpFormChecker();
      final result = checker.check(
        _buildPose(facingRight: true, bentArm: true),
      );

      expect(result.armsStraight.passed, isFalse);
      expect(result.armsStraight.cue, 'Straighten your arms');
      expect(result.firstFailingCue, 'Straighten your arms');
    });

    test('detects hands too forward (toward head) in both facing directions', () {
      for (final facingRight in [true, false]) {
        final checker = PushUpFormChecker();
        // +90px toward head on 200px torso = +0.45 (> 0.25) -> "Move hands back"
        final result = checker.check(
          _buildPose(facingRight: facingRight, wristOffsetX: 90),
        );

        expect(result.handsUnderShoulders.passed, isFalse);
        expect(result.handsUnderShoulders.cue, 'Move hands back');
      }
    });

    test('detects hands too back (toward feet) in both facing directions', () {
      for (final facingRight in [true, false]) {
        final checker = PushUpFormChecker();
        // -90px toward feet on 200px torso = -0.45 (< -0.25) -> "Move hands forward"
        final result = checker.check(
          _buildPose(facingRight: facingRight, wristOffsetX: -90),
        );

        expect(result.handsUnderShoulders.passed, isFalse);
        expect(result.handsUnderShoulders.cue, 'Move hands forward');
      }
    });

    test('detects hip sag (+y below line) and cues Lift your hips', () {
      final checker = PushUpFormChecker();
      final result = checker.check(
        _buildPose(facingRight: true, hipOffsetY: 55),
      );

      expect(result.backStraight.passed, isFalse);
      expect(result.backStraight.cue, 'Lift your hips');
    });

    test('detects hip pike (-y above line) and cues Lower your hips', () {
      final checker = PushUpFormChecker();
      final result = checker.check(
        _buildPose(facingRight: false, hipOffsetY: -55),
      );

      expect(result.backStraight.passed, isFalse);
      expect(result.backStraight.cue, 'Lower your hips');
    });

    test('detects upright standing body as not in push-up position', () {
      final checker = PushUpFormChecker();
      final standing = PoseDetectionResult(
        landmarks: {
          PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 200, 100),
          PoseJoint.leftElbow: _pt(PoseJoint.leftElbow, 200, 200),
          PoseJoint.leftWrist: _pt(PoseJoint.leftWrist, 200, 300),
          PoseJoint.leftHip: _pt(PoseJoint.leftHip, 205, 320),
          PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 205, 500),
        },
        imageWidth: 720,
        imageHeight: 480,
        rotationDegrees: 90,
        isMirrored: false,
        swapDimensionsForRotation: true,
      );

      final result = checker.check(standing);
      expect(result.bodyInFrame.passed, isFalse);
      expect(result.bodyInFrame.cue, 'Get into push-up position');
    });

    test('handles missing and low-confidence landmarks cleanly', () {
      final checker = PushUpFormChecker();

      final empty = checker.check(null);
      expect(empty.allPassed, isFalse);
      expect(empty.bodyInFrame.cue, 'Step into frame');

      final lowConf = checker.check(
        _buildPose(facingRight: true, confidence: 0.40),
      );
      expect(lowConf.allPassed, isFalse);
      expect(lowConf.bodyInFrame.cue, 'Step into frame');
    });
  });

  group('PushUpSetupFlow', () {
    final checker = PushUpFormChecker();
    final goodResult = checker.check(_buildPose(facingRight: true));
    final badResult = checker.check(
      _buildPose(facingRight: true, bentArm: true),
    );
    final badBackResult = PushUpFormCheckResult(
      armsStraight: const PushUpCheckStatus(
        label: 'Arms straight',
        passed: true,
      ),
      handsUnderShoulders: const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: true,
      ),
      backStraight: const PushUpCheckStatus(
        label: 'Back straight',
        passed: false,
        cue: 'Lift your hips',
      ),
      bodyInFrame: const PushUpCheckStatus(
        label: 'Body in frame',
        passed: true,
      ),
      backAngle: 138.0,
    );
    final recoveredBackResult = PushUpFormCheckResult(
      armsStraight: const PushUpCheckStatus(
        label: 'Arms straight',
        passed: true,
      ),
      handsUnderShoulders: const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: true,
      ),
      backStraight: const PushUpCheckStatus(
        label: 'Back straight',
        passed: true,
      ),
      bodyInFrame: const PushUpCheckStatus(
        label: 'Body in frame',
        passed: true,
      ),
      backAngle: 170.0,
    );

    test('holds 2s -> 3..2..1 countdown -> counting, and cancels on form break', () {
      final flow = PushUpSetupFlow();
      final t0 = DateTime(2026, 12, 22, 11, 45);

      expect(flow.update(badResult, now: t0).phase, PushUpSetupPhase.checkingForm);

      // Start holding good form.
      final holdStart = flow.update(goodResult, now: t0.add(const Duration(seconds: 1)));
      expect(holdStart.phase, PushUpSetupPhase.checkingForm);
      expect(holdStart.holdProgress, 0.0);

      final holdMid = flow.update(goodResult, now: t0.add(const Duration(seconds: 2)));
      expect(holdMid.phase, PushUpSetupPhase.checkingForm);
      expect(holdMid.holdProgress, closeTo(0.5, 0.01));

      // 2s elapsed -> enters READY_COUNTDOWN.
      final countdownStart = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 3)),
      );
      expect(countdownStart.phase, PushUpSetupPhase.readyCountdown);
      expect(countdownStart.countdownSeconds, 3);
      expect(countdownStart.voiceEvent, PushUpSetupVoiceEvent.startCountdown);

      // Form breaks mid-countdown -> cancels back to CHECKING_FORM.
      final cancelled = flow.update(
        badResult,
        now: t0.add(const Duration(milliseconds: 3500)),
      );
      expect(cancelled.phase, PushUpSetupPhase.checkingForm);
      expect(cancelled.voiceEvent, PushUpSetupVoiceEvent.cancelCountdown);

      // Hold again for full 2s + 3s countdown -> enters COUNTING.
      flow.update(goodResult, now: t0.add(const Duration(seconds: 4)));
      final cd2 = flow.update(goodResult, now: t0.add(const Duration(seconds: 6)));
      expect(cd2.phase, PushUpSetupPhase.readyCountdown);

      final counting = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 9)),
      );
      expect(counting.phase, PushUpSetupPhase.counting);
    });

    test('emits Keep your back straight once per >1s break during counting', () {
      final flow = PushUpSetupFlow();
      final t0 = DateTime(2026, 12, 22, 11, 45);

      // Reach COUNTING.
      flow.update(goodResult, now: t0);
      flow.update(goodResult, now: t0.add(const Duration(seconds: 2)));
      flow.update(goodResult, now: t0.add(const Duration(seconds: 5)));
      expect(flow.phase, PushUpSetupPhase.counting);

      // Bad back starts at t+6s, still under 1s at t+6.5s -> silent.
      expect(
        flow.update(badBackResult, now: t0.add(const Duration(seconds: 6))).voiceEvent,
        isNull,
      );
      expect(
        flow
            .update(
              badBackResult,
              now: t0.add(const Duration(milliseconds: 6500)),
            )
            .voiceEvent,
        isNull,
      );

      // >1s elapsed -> emits keepBackStraight once.
      expect(
        flow
            .update(
              badBackResult,
              now: t0.add(const Duration(milliseconds: 7100)),
            )
            .voiceEvent,
        PushUpSetupVoiceEvent.keepBackStraight,
      );
      // Stays bad -> does NOT repeat.
      expect(
        flow.update(badBackResult, now: t0.add(const Duration(seconds: 9))).voiceEvent,
        isNull,
      );

      // Recovers -> resets break flag so a future break announces once again.
      flow.update(recoveredBackResult, now: t0.add(const Duration(seconds: 10)));
      flow.update(badBackResult, now: t0.add(const Duration(seconds: 11)));
      expect(
        flow
            .update(
              badBackResult,
              now: t0.add(const Duration(milliseconds: 12100)),
            )
            .voiceEvent,
        PushUpSetupVoiceEvent.keepBackStraight,
      );
    });

    test('VoiceCoachingPolicy speaks countdown and back cue cleanly', () async {
      final coach = _SpyVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 22, 11, 45);

      await policy.handlePushUp(
        PushUpSnapshot(
          repCount: 0,
          phase: PushUpPhase.up,
          feedback: PushUpFeedback.ready,
          isTracking: true,
          setupPhase: PushUpSetupPhase.readyCountdown,
          voiceEvent: PushUpSetupVoiceEvent.startCountdown,
        ),
        now: t0,
      );
      await policy.handlePushUp(
        PushUpSnapshot(
          repCount: 1,
          phase: PushUpPhase.descending,
          feedback: PushUpFeedback.goLower,
          isTracking: true,
          setupPhase: PushUpSetupPhase.counting,
          voiceEvent: PushUpSetupVoiceEvent.keepBackStraight,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );

      expect(coach.spoken, [
        'Perfect form. Starting in 3, 2, 1, go',
        'Keep your back straight',
      ]);
    });
  });
}
