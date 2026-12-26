import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/body_side.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/high_knees_state.dart';
import 'package:form_ai/features/workout/domain/usecases/high_knees_rep_counter.dart';

PoseLandmarkPoint _pt(
  PoseJoint joint,
  double x,
  double y, {
  double likelihood = 0.95,
}) {
  return PoseLandmarkPoint(
    joint: joint,
    x: x,
    y: y,
    z: 0,
    likelihood: likelihood,
  );
}

void main() {
  group('HighKneesRepCounter', () {
    test('counts alternating knee raises separately (left = 1, right = 2, ...)', () {
      final counter = HighKneesRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      // Left knee up (ratio >= 0.0 for 2 frames) -> count = 1.
      counter.update(leftLiftRatio: 0.05, rightLiftRatio: -0.70, timestamp: t0);
      final left1 = counter.update(
        leftLiftRatio: 0.08,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(left1.repCount, 1);
      expect(left1.lastLeg, BodySide.left);
      expect(left1.leftPhase, HighKneesLegPhase.up);
      expect(left1.feedback, HighKneesFeedback.repCounted);

      // Left comes down, right knee goes up -> count = 2.
      counter.update(
        leftLiftRatio: -0.40,
        rightLiftRatio: 0.04,
        timestamp: t0.add(const Duration(milliseconds: 450)),
      );
      final right2 = counter.update(
        leftLiftRatio: -0.50,
        rightLiftRatio: 0.06,
        timestamp: t0.add(const Duration(milliseconds: 520)),
      );
      expect(right2.repCount, 2);
      expect(right2.lastLeg, BodySide.right);
      expect(right2.leftPhase, HighKneesLegPhase.down);
      expect(right2.rightPhase, HighKneesLegPhase.up);

      // Right comes down, left up again -> count = 3.
      counter.update(
        leftLiftRatio: 0.05,
        rightLiftRatio: -0.45,
        timestamp: t0.add(const Duration(milliseconds: 950)),
      );
      final left3 = counter.update(
        leftLiftRatio: 0.07,
        rightLiftRatio: -0.60,
        timestamp: t0.add(const Duration(milliseconds: 1020)),
      );
      expect(left3.repCount, 3);
      expect(left3.lastLeg, BodySide.left);
    });

    test('prevents same leg from double counting before returning below deadband', () {
      final counter = HighKneesRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      // Left knee reaches up -> count = 1.
      counter.update(leftLiftRatio: 0.05, rightLiftRatio: -0.70, timestamp: t0);
      counter.update(
        leftLiftRatio: 0.06,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.repCount, 1);

      // Oscillate near hip level (above -0.18 deadband) -> must NOT count again.
      final ratios = [-0.05, -0.12, 0.03, 0.05, -0.10, 0.02, 0.08];
      for (var i = 0; i < ratios.length; i++) {
        counter.update(
          leftLiftRatio: ratios[i],
          rightLiftRatio: -0.70,
          timestamp: t0.add(Duration(milliseconds: 400 + i * 100)),
        );
      }
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.leftPhase, HighKneesLegPhase.up);

      // Drop clearly below deadband (-0.18) for 2 frames -> re-arms left leg.
      counter.update(
        leftLiftRatio: -0.35,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(seconds: 2)),
      );
      counter.update(
        leftLiftRatio: -0.40,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 2100)),
      );
      expect(counter.snapshot.leftPhase, HighKneesLegPhase.down);

      // Now lifting left again counts rep 2.
      counter.update(
        leftLiftRatio: 0.04,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 2400)),
      );
      counter.update(
        leftLiftRatio: 0.06,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 2480)),
      );
      expect(counter.snapshot.repCount, 2);
    });

    test('rejects half-rep knee raises below hip level and cues Knees higher', () {
      final counter = HighKneesRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      // Lift knee partially (above -0.45 attempt threshold, below 0.0 hip line).
      counter.update(leftLiftRatio: -0.30, rightLiftRatio: -0.70, timestamp: t0);
      counter.update(
        leftLiftRatio: -0.22,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.leftPhase, HighKneesLegPhase.raising);
      expect(counter.snapshot.repCount, 0);

      // Drop back down below -0.55 without reaching hip level.
      counter.update(
        leftLiftRatio: -0.65,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 200)),
      );
      final rejected = counter.update(
        leftLiftRatio: -0.70,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 280)),
      );
      expect(rejected.repCount, 0);
      expect(rejected.leftPhase, HighKneesLegPhase.down);
      expect(rejected.feedback, HighKneesFeedback.kneesHigher);
    });

    test('supports fast alternating steps at 2 steps per second without missing', () {
      final counter = HighKneesRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      // 6 steps in 3 seconds (500ms per step).
      for (var step = 0; step < 6; step++) {
        final isLeft = step.isEven;
        final base = t0.add(Duration(milliseconds: step * 500));
        // Frame 1: drive knee up while previous drops below deadband.
        counter.update(
          leftLiftRatio: isLeft ? 0.04 : -0.50,
          rightLiftRatio: isLeft ? -0.50 : 0.04,
          timestamp: base,
        );
        // Frame 2: confirm up.
        counter.update(
          leftLiftRatio: isLeft ? 0.08 : -0.60,
          rightLiftRatio: isLeft ? -0.60 : 0.08,
          timestamp: base.add(const Duration(milliseconds: 80)),
        );
        // Frame 3: swap transition.
        counter.update(
          leftLiftRatio: isLeft ? -0.45 : -0.45,
          rightLiftRatio: isLeft ? -0.45 : -0.45,
          timestamp: base.add(const Duration(milliseconds: 250)),
        );
        expect(
          counter.snapshot.repCount,
          step + 1,
          reason: 'Missed fast step ${step + 1}',
        );
      }
    });

    test('missing or non-finite landmarks pause safely without losing count', () {
      final counter = HighKneesRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 0);

      // Count 1 left step.
      counter.update(leftLiftRatio: 0.05, rightLiftRatio: -0.70, timestamp: t0);
      counter.update(
        leftLiftRatio: 0.06,
        rightLiftRatio: -0.70,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.repCount, 1);

      // Lose landmarks.
      final lost = counter.update(
        leftLiftRatio: null,
        rightLiftRatio: double.nan,
        timestamp: t0.add(const Duration(milliseconds: 300)),
      );
      expect(lost.repCount, 1);
      expect(lost.isTracking, isFalse);
      expect(lost.feedback, HighKneesFeedback.noPerson);

      // Recover and raise right knee -> counts 2.
      counter.update(
        leftLiftRatio: -0.65,
        rightLiftRatio: 0.04,
        timestamp: t0.add(const Duration(milliseconds: 600)),
      );
      final recovered = counter.update(
        leftLiftRatio: -0.65,
        rightLiftRatio: 0.06,
        timestamp: t0.add(const Duration(milliseconds: 680)),
      );
      expect(recovered.isTracking, isTrue);
      expect(recovered.repCount, 2);
      expect(recovered.lastLeg, BodySide.right);
    });

    test('extractSignals normalizes knee lift ratio relative to torso length', () {
      // Torso length = 150 (shoulder y=150, hip y=300).
      // Left knee at y=285 -> (300-285)/150 = +0.10 (above hip!).
      // Right knee at y=405 -> (300-405)/150 = -0.70 (standing).
      final pose = PoseDetectionResult(
        landmarks: {
          PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 200, 150),
          PoseJoint.rightShoulder: _pt(PoseJoint.rightShoulder, 280, 150),
          PoseJoint.leftHip: _pt(PoseJoint.leftHip, 210, 300),
          PoseJoint.rightHip: _pt(PoseJoint.rightHip, 270, 300),
          PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 210, 285),
          PoseJoint.rightKnee: _pt(PoseJoint.rightKnee, 270, 405),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 0,
        isMirrored: false,
        swapDimensionsForRotation: false,
      );

      final signals = HighKneesRepCounter.extractSignals(pose);
      expect(signals, isNotNull);
      expect(signals!.leftLiftRatio, closeTo(0.10, 1e-6));
      expect(signals.rightLiftRatio, closeTo(-0.70, 1e-6));
    });

    test('reset clears count, phases, lastLeg, and feedback', () {
      final counter = HighKneesRepCounter();
      counter.update(leftLiftRatio: 0.05, rightLiftRatio: -0.70);
      counter.update(leftLiftRatio: 0.06, rightLiftRatio: -0.70);
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.leftPhase, HighKneesLegPhase.down);
      expect(counter.snapshot.rightPhase, HighKneesLegPhase.down);
      expect(counter.snapshot.lastLeg, isNull);
      expect(counter.snapshot.feedback, HighKneesFeedback.ready);
      expect(counter.snapshot.isTracking, isFalse);
    });
  });
}
