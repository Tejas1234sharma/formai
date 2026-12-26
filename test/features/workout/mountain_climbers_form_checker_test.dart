import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/mountain_climbers_form_check.dart';
import 'package:form_ai/features/workout/domain/entities/mountain_climbers_state.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/mountain_climbers_form_checker.dart';
import 'package:form_ai/features/workout/domain/usecases/mountain_climbers_setup_flow.dart';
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

PoseDetectionResult _buildPlankPose({
  double wristOffsetX = 0,
  double hipOffsetY = 0,
  bool upright = false,
  double confidence = 0.92,
}) {
  if (upright) {
    return PoseDetectionResult(
      landmarks: {
        PoseJoint.leftShoulder: _pt(
          PoseJoint.leftShoulder,
          240,
          120,
          likelihood: confidence,
        ),
        PoseJoint.leftWrist: _pt(
          PoseJoint.leftWrist,
          240,
          260,
          likelihood: confidence,
        ),
        PoseJoint.leftHip: _pt(
          PoseJoint.leftHip,
          240,
          300,
          likelihood: confidence,
        ),
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          240,
          500,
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

  return PoseDetectionResult(
    landmarks: {
      PoseJoint.leftShoulder: _pt(
        PoseJoint.leftShoulder,
        360,
        240,
        likelihood: confidence,
      ),
      PoseJoint.leftWrist: _pt(
        PoseJoint.leftWrist,
        360 + wristOffsetX,
        380,
        likelihood: confidence,
      ),
      PoseJoint.leftHip: _pt(
        PoseJoint.leftHip,
        220,
        280 + hipOffsetY,
        likelihood: confidence,
      ),
      PoseJoint.leftAnkle: _pt(
        PoseJoint.leftAnkle,
        80,
        320,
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
  group('MountainClimbersFormChecker', () {
    test('passes all three checks for straight plank with shoulders over wrists', () {
      final checker = MountainClimbersFormChecker();
      final result = checker.check(_buildPlankPose());

      expect(result.allPassed, isTrue);
      expect(result.bodyInFrame.passed, isTrue);
      expect(result.shouldersAboveWrists.passed, isTrue);
      expect(result.bodyStraight.passed, isTrue);
      expect(result.firstFailingCue, isNull);
    });

    test('fails bodyInFrame when missing or standing upright', () {
      final checker = MountainClimbersFormChecker();
      expect(checker.check(null).bodyInFrame.cue, 'Step into frame');

      final upright = MountainClimbersFormChecker().check(
        _buildPlankPose(upright: true),
      );
      expect(upright.bodyInFrame.passed, isFalse);
      expect(upright.bodyInFrame.cue, 'Get into plank position');
    });

    test('fails shouldersAboveWrists when hands drift far from shoulders', () {
      final checker = MountainClimbersFormChecker();
      // 80px offset on ~145px torso ≈ 0.55 (> 0.35).
      final result = checker.check(_buildPlankPose(wristOffsetX: 80));

      expect(result.shouldersAboveWrists.passed, isFalse);
      expect(result.shouldersAboveWrists.cue, 'Stack shoulders over wrists');
    });

    test('fails bodyStraight with sag or pike cue', () {
      final sag = MountainClimbersFormChecker().check(
        _buildPlankPose(hipOffsetY: 55),
      );
      expect(sag.bodyStraight.passed, isFalse);
      expect(sag.bodyStraight.cue, 'Lift your hips');

      final pike = MountainClimbersFormChecker().check(
        _buildPlankPose(hipOffsetY: -55),
      );
      expect(pike.bodyStraight.passed, isFalse);
      expect(pike.bodyStraight.cue, 'Lower your hips');
    });
  });

  group('MountainClimbersSetupFlow', () {
    final good = MountainClimbersFormChecker().check(_buildPlankPose());
    final bad = MountainClimbersFormChecker().check(
      _buildPlankPose(wristOffsetX: 80),
    );

    test('holds 2s -> 3..2..1 countdown -> counting, and cancels on break', () {
      final flow = MountainClimbersSetupFlow();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      expect(
        flow.update(bad, now: t0).phase,
        MountainClimbersSetupPhase.checkingForm,
      );

      flow.update(good, now: t0.add(const Duration(seconds: 1)));
      final cd = flow.update(good, now: t0.add(const Duration(seconds: 3)));
      expect(cd.phase, MountainClimbersSetupPhase.readyCountdown);
      expect(cd.voiceEvent, MountainClimbersSetupVoiceEvent.startCountdown);

      final cancelled = flow.update(
        bad,
        now: t0.add(const Duration(milliseconds: 3500)),
      );
      expect(cancelled.phase, MountainClimbersSetupPhase.checkingForm);
      expect(
        cancelled.voiceEvent,
        MountainClimbersSetupVoiceEvent.cancelCountdown,
      );

      flow.update(good, now: t0.add(const Duration(seconds: 4)));
      flow.update(good, now: t0.add(const Duration(seconds: 6)));
      final counting = flow.update(
        good,
        now: t0.add(const Duration(seconds: 9)),
      );
      expect(counting.phase, MountainClimbersSetupPhase.counting);
    });
  });

  group('VoiceCoachingPolicy mountain climbers cues', () {
    test('speaks first failing cue with cooldown, countdown, count, and Knee to chest', () async {
      final coach = _SpyVoiceCoach();
      final policy = VoiceCoachingPolicy(
        coach: coach,
        cueCooldown: const Duration(seconds: 4),
      );
      final t0 = DateTime(2026, 12, 26, 14, 30);

      const failingWrists = MountainClimbersFormCheckResult(
        bodyInFrame: MountainClimbersCheckStatus(
          label: 'Full body (side view)',
          passed: true,
        ),
        shouldersAboveWrists: MountainClimbersCheckStatus(
          label: 'Shoulders above wrists',
          passed: false,
          cue: 'Stack shoulders over wrists',
        ),
        bodyStraight: MountainClimbersCheckStatus(
          label: 'Body straight',
          passed: true,
        ),
      );

      await policy.handleMountainClimbers(
        const MountainClimbersSnapshot(
          repCount: 0,
          leftPhase: MountainClimbersLegPhase.extended,
          rightPhase: MountainClimbersLegPhase.extended,
          feedback: MountainClimbersFeedback.ready,
          isTracking: true,
          setupPhase: MountainClimbersSetupPhase.checkingForm,
          formCheck: failingWrists,
        ),
        now: t0,
      );
      await policy.handleMountainClimbers(
        const MountainClimbersSnapshot(
          repCount: 0,
          leftPhase: MountainClimbersLegPhase.extended,
          rightPhase: MountainClimbersLegPhase.extended,
          feedback: MountainClimbersFeedback.ready,
          isTracking: true,
          setupPhase: MountainClimbersSetupPhase.checkingForm,
          formCheck: failingWrists,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );

      await policy.handleMountainClimbers(
        const MountainClimbersSnapshot(
          repCount: 0,
          leftPhase: MountainClimbersLegPhase.extended,
          rightPhase: MountainClimbersLegPhase.extended,
          feedback: MountainClimbersFeedback.ready,
          isTracking: true,
          setupPhase: MountainClimbersSetupPhase.readyCountdown,
          voiceEvent: MountainClimbersSetupVoiceEvent.startCountdown,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );

      await policy.handleMountainClimbers(
        const MountainClimbersSnapshot(
          repCount: 1,
          leftPhase: MountainClimbersLegPhase.kneeIn,
          rightPhase: MountainClimbersLegPhase.extended,
          feedback: MountainClimbersFeedback.repCounted,
          isTracking: true,
          setupPhase: MountainClimbersSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 9)),
      );

      await policy.handleMountainClimbers(
        const MountainClimbersSnapshot(
          repCount: 1,
          leftPhase: MountainClimbersLegPhase.extended,
          rightPhase: MountainClimbersLegPhase.extended,
          feedback: MountainClimbersFeedback.kneeToChest,
          isTracking: true,
          setupPhase: MountainClimbersSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 12)),
      );

      expect(coach.spoken, [
        'Stack shoulders over wrists',
        'Perfect form. Starting in 3, 2, 1, go',
        'One',
        'Knee to chest',
      ]);
    });
  });
}
