import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/high_knees_form_check.dart';
import 'package:form_ai/features/workout/domain/entities/high_knees_state.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/high_knees_form_checker.dart';
import 'package:form_ai/features/workout/domain/usecases/high_knees_setup_flow.dart';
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
  double shoulderShiftX = 0,
  bool includeAnkles = true,
  double confidence = 0.92,
}) {
  return PoseDetectionResult(
    landmarks: {
      PoseJoint.leftShoulder: _pt(
        PoseJoint.leftShoulder,
        200 + shoulderShiftX,
        150,
        likelihood: confidence,
      ),
      PoseJoint.rightShoulder: _pt(
        PoseJoint.rightShoulder,
        280 + shoulderShiftX,
        150,
        likelihood: confidence,
      ),
      PoseJoint.leftHip: _pt(
        PoseJoint.leftHip,
        210,
        300,
        likelihood: confidence,
      ),
      PoseJoint.rightHip: _pt(
        PoseJoint.rightHip,
        270,
        300,
        likelihood: confidence,
      ),
      PoseJoint.leftKnee: _pt(
        PoseJoint.leftKnee,
        210,
        410,
        likelihood: confidence,
      ),
      PoseJoint.rightKnee: _pt(
        PoseJoint.rightKnee,
        270,
        410,
        likelihood: confidence,
      ),
      if (includeAnkles) ...{
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          210,
          520,
          likelihood: confidence,
        ),
        PoseJoint.rightAnkle: _pt(
          PoseJoint.rightAnkle,
          270,
          520,
          likelihood: confidence,
        ),
      },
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
  group('HighKneesFormChecker', () {
    test('passes all three checks when standing straight with full body visible', () {
      final checker = HighKneesFormChecker();
      final result = checker.check(_buildPose());

      expect(result.allPassed, isTrue);
      expect(result.bodyInFrame.passed, isTrue);
      expect(result.bothLegsVisible.passed, isTrue);
      expect(result.standingStraight.passed, isTrue);
      expect(result.firstFailingCue, isNull);
    });

    test('fails cleanly when pose is missing or legs are occluded', () {
      final checker = HighKneesFormChecker();

      final empty = checker.check(null);
      expect(empty.allPassed, isFalse);
      expect(empty.bodyInFrame.cue, 'Step into frame');

      final noAnkles = checker.check(_buildPose(includeAnkles: false));
      expect(noAnkles.allPassed, isFalse);
      expect(noAnkles.bothLegsVisible.passed, isFalse);
      expect(noAnkles.bothLegsVisible.cue, 'Keep both legs in view');
    });

    test('fails standingStraight when torso leans beyond 25 degrees', () {
      final checker = HighKneesFormChecker();
      // 90px shift on 150px torso = atan2(90,150) ≈ 31° (> 25°).
      final leaning = checker.check(_buildPose(shoulderShiftX: 90));

      expect(leaning.standingStraight.passed, isFalse);
      expect(leaning.standingStraight.cue, 'Stand up straight');
      expect(leaning.firstFailingCue, 'Stand up straight');
    });
  });

  group('HighKneesSetupFlow', () {
    final checker = HighKneesFormChecker();
    final good = checker.check(_buildPose());
    final bad = checker.check(_buildPose(includeAnkles: false));

    test('holds 2s -> 3..2..1 countdown -> counting, and cancels on form break', () {
      final flow = HighKneesSetupFlow();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      expect(
        flow.update(bad, now: t0).phase,
        HighKneesSetupPhase.checkingForm,
      );

      flow.update(good, now: t0.add(const Duration(seconds: 1)));
      final cd = flow.update(good, now: t0.add(const Duration(seconds: 3)));
      expect(cd.phase, HighKneesSetupPhase.readyCountdown);
      expect(cd.voiceEvent, HighKneesSetupVoiceEvent.startCountdown);

      final cancelled = flow.update(
        bad,
        now: t0.add(const Duration(milliseconds: 3500)),
      );
      expect(cancelled.phase, HighKneesSetupPhase.checkingForm);
      expect(cancelled.voiceEvent, HighKneesSetupVoiceEvent.cancelCountdown);

      flow.update(good, now: t0.add(const Duration(seconds: 4)));
      flow.update(good, now: t0.add(const Duration(seconds: 6)));
      final counting = flow.update(
        good,
        now: t0.add(const Duration(seconds: 9)),
      );
      expect(counting.phase, HighKneesSetupPhase.counting);
    });
  });

  group('VoiceCoachingPolicy high knees cues', () {
    test('speaks first failing cue with cooldown, countdown, count, and Knees higher', () async {
      final coach = _SpyVoiceCoach();
      final policy = VoiceCoachingPolicy(
        coach: coach,
        cueCooldown: const Duration(seconds: 4),
      );
      final t0 = DateTime(2026, 12, 26, 14, 0);

      const failingPosture = HighKneesFormCheckResult(
        bodyInFrame: HighKneesCheckStatus(
          label: 'Full body in frame',
          passed: true,
        ),
        bothLegsVisible: HighKneesCheckStatus(
          label: 'Both legs visible',
          passed: true,
        ),
        standingStraight: HighKneesCheckStatus(
          label: 'Standing straight',
          passed: false,
          cue: 'Stand up straight',
        ),
      );

      await policy.handleHighKnees(
        const HighKneesSnapshot(
          repCount: 0,
          leftPhase: HighKneesLegPhase.down,
          rightPhase: HighKneesLegPhase.down,
          feedback: HighKneesFeedback.ready,
          isTracking: true,
          setupPhase: HighKneesSetupPhase.checkingForm,
          formCheck: failingPosture,
        ),
        now: t0,
      );
      await policy.handleHighKnees(
        const HighKneesSnapshot(
          repCount: 0,
          leftPhase: HighKneesLegPhase.down,
          rightPhase: HighKneesLegPhase.down,
          feedback: HighKneesFeedback.ready,
          isTracking: true,
          setupPhase: HighKneesSetupPhase.checkingForm,
          formCheck: failingPosture,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );

      await policy.handleHighKnees(
        const HighKneesSnapshot(
          repCount: 0,
          leftPhase: HighKneesLegPhase.down,
          rightPhase: HighKneesLegPhase.down,
          feedback: HighKneesFeedback.ready,
          isTracking: true,
          setupPhase: HighKneesSetupPhase.readyCountdown,
          voiceEvent: HighKneesSetupVoiceEvent.startCountdown,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );

      await policy.handleHighKnees(
        const HighKneesSnapshot(
          repCount: 1,
          leftPhase: HighKneesLegPhase.up,
          rightPhase: HighKneesLegPhase.down,
          feedback: HighKneesFeedback.repCounted,
          isTracking: true,
          setupPhase: HighKneesSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 9)),
      );

      await policy.handleHighKnees(
        const HighKneesSnapshot(
          repCount: 1,
          leftPhase: HighKneesLegPhase.down,
          rightPhase: HighKneesLegPhase.down,
          feedback: HighKneesFeedback.kneesHigher,
          isTracking: true,
          setupPhase: HighKneesSetupPhase.counting,
        ),
        now: t0.add(const Duration(seconds: 12)),
      );

      expect(coach.spoken, [
        'Stand up straight',
        'Perfect form. Starting in 3, 2, 1, go',
        'One',
        'Knees higher',
      ]);
    });
  });
}
