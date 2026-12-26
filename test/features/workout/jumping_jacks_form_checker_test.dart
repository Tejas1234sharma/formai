import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/jumping_jacks_form_check.dart';
import 'package:form_ai/features/workout/domain/entities/jumping_jacks_state.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/jumping_jacks_form_checker.dart';
import 'package:form_ai/features/workout/domain/usecases/jumping_jacks_setup_flow.dart';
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

/// Builds a portrait front-view jumping jacks setup pose in a 480x640 frame.
PoseDetectionResult _buildFrontPose({
  double shoulderHalfWidth = 55,
  double centerX = 240,
  double wristOffsetX = 90,
  bool includeWrists = true,
  double confidence = 0.92,
}) {
  return PoseDetectionResult(
    landmarks: {
      PoseJoint.nose: _pt(PoseJoint.nose, centerX, 120, likelihood: confidence),
      PoseJoint.leftShoulder: _pt(
        PoseJoint.leftShoulder,
        centerX - shoulderHalfWidth,
        180,
        likelihood: confidence,
      ),
      PoseJoint.rightShoulder: _pt(
        PoseJoint.rightShoulder,
        centerX + shoulderHalfWidth,
        180,
        likelihood: confidence,
      ),
      PoseJoint.leftElbow: _pt(
        PoseJoint.leftElbow,
        centerX - shoulderHalfWidth - 20,
        245,
        likelihood: confidence,
      ),
      PoseJoint.rightElbow: _pt(
        PoseJoint.rightElbow,
        centerX + shoulderHalfWidth + 20,
        245,
        likelihood: confidence,
      ),
      if (includeWrists) ...{
        PoseJoint.leftWrist: _pt(
          PoseJoint.leftWrist,
          centerX - wristOffsetX,
          305,
          likelihood: confidence,
        ),
        PoseJoint.rightWrist: _pt(
          PoseJoint.rightWrist,
          centerX + wristOffsetX,
          305,
          likelihood: confidence,
        ),
      },
      PoseJoint.leftHip: _pt(
        PoseJoint.leftHip,
        centerX - 36,
        320,
        likelihood: confidence,
      ),
      PoseJoint.rightHip: _pt(
        PoseJoint.rightHip,
        centerX + 36,
        320,
        likelihood: confidence,
      ),
      PoseJoint.leftKnee: _pt(
        PoseJoint.leftKnee,
        centerX - 32,
        420,
        likelihood: confidence,
      ),
      PoseJoint.rightKnee: _pt(
        PoseJoint.rightKnee,
        centerX + 32,
        420,
        likelihood: confidence,
      ),
      PoseJoint.leftAnkle: _pt(
        PoseJoint.leftAnkle,
        centerX - 28,
        520,
        likelihood: confidence,
      ),
      PoseJoint.rightAnkle: _pt(
        PoseJoint.rightAnkle,
        centerX + 28,
        520,
        likelihood: confidence,
      ),
    },
    imageWidth: 480,
    imageHeight: 640,
    rotationDegrees: 0,
    isMirrored: false,
    swapDimensionsForRotation: false,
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
  group('JumpingJacksFormChecker', () {
    test('passes all three checks for centered front-view pose with side space', () {
      final checker = JumpingJacksFormChecker();
      final result = checker.check(_buildFrontPose());

      expect(result.allPassed, isTrue);
      expect(result.bodyInFrame.passed, isTrue);
      expect(result.limbsVisible.passed, isTrue);
      expect(result.enoughSpace.passed, isTrue);
      expect(result.firstFailingCue, isNull);
    });

    test('fails cleanly when pose is missing or low-confidence', () {
      final checker = JumpingJacksFormChecker();

      final empty = checker.check(null);
      expect(empty.allPassed, isFalse);
      expect(empty.bodyInFrame.cue, 'Step into frame');

      final lowConf = checker.check(_buildFrontPose(confidence: 0.35));
      expect(lowConf.allPassed, isFalse);
      expect(lowConf.bodyInFrame.passed, isFalse);
    });

    test('fails bodyInFrame when user stands sideways instead of front view', () {
      final checker = JumpingJacksFormChecker();
      // Shoulder width = 20px / torso = 140px = 0.14 (< 0.40) -> side view.
      final result = checker.check(_buildFrontPose(shoulderHalfWidth: 10));

      expect(result.bodyInFrame.passed, isFalse);
      expect(result.bodyInFrame.cue, 'Face the camera front-on');
    });

    test('fails limbsVisible when wrists are missing', () {
      final checker = JumpingJacksFormChecker();
      final result = checker.check(_buildFrontPose(includeWrists: false));

      expect(result.limbsVisible.passed, isFalse);
      expect(result.limbsVisible.cue, 'Keep arms and legs in view');
    });

    test('fails enoughSpace when too close or shifted near frame edge', () {
      final checker = JumpingJacksFormChecker();

      // Shoulders 260px / 480px = 0.54 (> 0.45) -> too close.
      final tooClose = checker.check(
        _buildFrontPose(shoulderHalfWidth: 130, wristOffsetX: 160),
      );
      expect(tooClose.enoughSpace.passed, isFalse);
      expect(tooClose.enoughSpace.cue, 'Step back for more space');

      // Shifted far left -> tiny left margin.
      final shiftedLeft = checker.check(
        _buildFrontPose(centerX: 95, wristOffsetX: 80),
      );
      expect(shiftedLeft.enoughSpace.passed, isFalse);
      expect(shiftedLeft.enoughSpace.cue, 'Center yourself with side space');
    });
  });

  group('JumpingJacksSetupFlow', () {
    final checker = JumpingJacksFormChecker();
    final goodResult = checker.check(_buildFrontPose());
    final badResult = checker.check(_buildFrontPose(includeWrists: false));

    test('holds 2s -> 3..2..1 countdown -> counting, and cancels on form break', () {
      final flow = JumpingJacksSetupFlow();
      final t0 = DateTime(2026, 12, 26, 13, 0);

      expect(
        flow.update(badResult, now: t0).phase,
        JumpingJacksSetupPhase.checkingForm,
      );

      flow.update(goodResult, now: t0.add(const Duration(seconds: 1)));
      final mid = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(mid.phase, JumpingJacksSetupPhase.checkingForm);
      expect(mid.holdProgress, closeTo(0.5, 0.01));

      final cdStart = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 3)),
      );
      expect(cdStart.phase, JumpingJacksSetupPhase.readyCountdown);
      expect(cdStart.countdownSeconds, 3);
      expect(cdStart.voiceEvent, JumpingJacksSetupVoiceEvent.startCountdown);

      // Break mid-countdown -> cancels back to checkingForm.
      final cancelled = flow.update(
        badResult,
        now: t0.add(const Duration(milliseconds: 3500)),
      );
      expect(cancelled.phase, JumpingJacksSetupPhase.checkingForm);
      expect(cancelled.voiceEvent, JumpingJacksSetupVoiceEvent.cancelCountdown);

      // Complete fresh 2s hold + 3s countdown -> enters counting.
      flow.update(goodResult, now: t0.add(const Duration(seconds: 4)));
      flow.update(goodResult, now: t0.add(const Duration(seconds: 6)));
      final counting = flow.update(
        goodResult,
        now: t0.add(const Duration(seconds: 9)),
      );
      expect(counting.phase, JumpingJacksSetupPhase.counting);
    });
  });

  group('VoiceCoachingPolicy jumping jacks cues', () {
    test('speaks first failing cue with cooldown, countdown, rep count, and sync cue', () async {
      final coach = _SpyVoiceCoach();
      final policy = VoiceCoachingPolicy(
        coach: coach,
        cueCooldown: const Duration(seconds: 4),
      );
      final t0 = DateTime(2026, 12, 26, 13, 0);

      const failingSpace = JumpingJacksFormCheckResult(
        bodyInFrame: JumpingJacksCheckStatus(
          label: 'Full body (front view)',
          passed: true,
        ),
        limbsVisible: JumpingJacksCheckStatus(
          label: 'Arms & legs visible',
          passed: true,
        ),
        enoughSpace: JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: false,
          cue: 'Step back for more space',
        ),
      );

      await policy.handleJumpingJacks(
        const JumpingJacksSnapshot(
          repCount: 0,
          phase: JumpingJacksPhase.closed,
          feedback: JumpingJacksFeedback.ready,
          isTracking: true,
          setupPhase: JumpingJacksSetupPhase.checkingForm,
          formCheck: failingSpace,
        ),
        now: t0,
      );
      // Duplicate immediately suppressed.
      await policy.handleJumpingJacks(
        const JumpingJacksSnapshot(
          repCount: 0,
          phase: JumpingJacksPhase.closed,
          feedback: JumpingJacksFeedback.ready,
          isTracking: true,
          setupPhase: JumpingJacksSetupPhase.checkingForm,
          formCheck: failingSpace,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );

      await policy.handleJumpingJacks(
        const JumpingJacksSnapshot(
          repCount: 0,
          phase: JumpingJacksPhase.closed,
          feedback: JumpingJacksFeedback.ready,
          isTracking: true,
          setupPhase: JumpingJacksSetupPhase.readyCountdown,
          voiceEvent: JumpingJacksSetupVoiceEvent.startCountdown,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );

      await policy.handleJumpingJacks(
        const JumpingJacksSnapshot(
          repCount: 1,
          phase: JumpingJacksPhase.closed,
          feedback: JumpingJacksFeedback.repCounted,
          isTracking: true,
          setupPhase: JumpingJacksSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 9)),
      );

      await policy.handleJumpingJacks(
        const JumpingJacksSnapshot(
          repCount: 1,
          phase: JumpingJacksPhase.closed,
          feedback: JumpingJacksFeedback.armsUpLegsOut,
          isTracking: true,
          setupPhase: JumpingJacksSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 12)),
      );

      expect(coach.spoken, [
        'Step back for more space',
        'Perfect form. Starting in 3, 2, 1, go',
        'One',
        'Arms up, legs out together',
      ]);
    });
  });
}
