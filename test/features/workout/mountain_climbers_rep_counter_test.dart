import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/body_side.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/mountain_climbers_state.dart';
import 'package:form_ai/features/workout/domain/usecases/mountain_climbers_rep_counter.dart';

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
  group('MountainClimbersRepCounter', () {
    test('counts alternating knee drives (left = 1, right = 2, left = 3)', () {
      final counter = MountainClimbersRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      // Left knee driven in (< 90° for 2 frames) -> 1.
      counter.update(leftKneeAngle: 82, rightKneeAngle: 170, timestamp: t0);
      final left1 = counter.update(
        leftKneeAngle: 76,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(left1.repCount, 1);
      expect(left1.lastLeg, BodySide.left);
      expect(left1.leftPhase, MountainClimbersLegPhase.kneeIn);
      expect(left1.feedback, MountainClimbersFeedback.repCounted);

      // Left extends back out, right drives in -> 2.
      counter.update(
        leftKneeAngle: 162,
        rightKneeAngle: 85,
        timestamp: t0.add(const Duration(milliseconds: 450)),
      );
      final right2 = counter.update(
        leftKneeAngle: 168,
        rightKneeAngle: 78,
        timestamp: t0.add(const Duration(milliseconds: 520)),
      );
      expect(right2.repCount, 2);
      expect(right2.lastLeg, BodySide.right);
      expect(right2.leftPhase, MountainClimbersLegPhase.extended);
      expect(right2.rightPhase, MountainClimbersLegPhase.kneeIn);

      // Right extends, left drives in again -> 3.
      counter.update(
        leftKneeAngle: 84,
        rightKneeAngle: 165,
        timestamp: t0.add(const Duration(milliseconds: 950)),
      );
      final left3 = counter.update(
        leftKneeAngle: 78,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 1020)),
      );
      expect(left3.repCount, 3);
      expect(left3.lastLeg, BodySide.left);
    });

    test('prevents same leg from double counting until knee angle > 140°', () {
      final counter = MountainClimbersRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      // Left drives in -> count 1.
      counter.update(leftKneeAngle: 80, rightKneeAngle: 170, timestamp: t0);
      counter.update(
        leftKneeAngle: 75,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.repCount, 1);

      // Oscillate below 140° -> must NOT count again.
      final angles = [98.0, 120.0, 82.0, 132.0, 85.0, 118.0, 79.0];
      for (var i = 0; i < angles.length; i++) {
        counter.update(
          leftKneeAngle: angles[i],
          rightKneeAngle: 170,
          timestamp: t0.add(Duration(milliseconds: 400 + i * 100)),
        );
      }
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.leftPhase, MountainClimbersLegPhase.kneeIn);

      // Extend cleanly past 140° for 2 frames -> re-arms left leg.
      counter.update(
        leftKneeAngle: 150,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(seconds: 2)),
      );
      counter.update(
        leftKneeAngle: 160,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 2100)),
      );
      expect(counter.snapshot.leftPhase, MountainClimbersLegPhase.extended);

      // Drive left in again -> count 2.
      counter.update(
        leftKneeAngle: 82,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 2400)),
      );
      counter.update(
        leftKneeAngle: 76,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 2480)),
      );
      expect(counter.snapshot.repCount, 2);
    });

    test('rejects half-rep drives and cues Knee to chest', () {
      final counter = MountainClimbersRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      // Bends partially to 108° (above 90° target) then extends back > 140°.
      counter.update(leftKneeAngle: 112, rightKneeAngle: 170, timestamp: t0);
      counter.update(
        leftKneeAngle: 108,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.leftPhase, MountainClimbersLegPhase.driving);
      expect(counter.snapshot.repCount, 0);

      counter.update(
        leftKneeAngle: 155,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 200)),
      );
      final rejected = counter.update(
        leftKneeAngle: 165,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 280)),
      );
      expect(rejected.repCount, 0);
      expect(rejected.leftPhase, MountainClimbersLegPhase.extended);
      expect(rejected.feedback, MountainClimbersFeedback.kneeToChest);
    });

    test('supports fast alternating drives at 2 drives per second', () {
      final counter = MountainClimbersRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      for (var i = 0; i < 6; i++) {
        final isLeft = i.isEven;
        final base = t0.add(Duration(milliseconds: i * 500));
        counter.update(
          leftKneeAngle: isLeft ? 80 : 160,
          rightKneeAngle: isLeft ? 160 : 80,
          timestamp: base,
        );
        counter.update(
          leftKneeAngle: isLeft ? 75 : 168,
          rightKneeAngle: isLeft ? 168 : 75,
          timestamp: base.add(const Duration(milliseconds: 80)),
        );
        counter.update(
          leftKneeAngle: 150,
          rightKneeAngle: 150,
          timestamp: base.add(const Duration(milliseconds: 250)),
        );
        expect(counter.snapshot.repCount, i + 1, reason: 'Missed drive ${i + 1}');
      }
    });

    test('missing or non-finite landmarks pause safely without losing count', () {
      final counter = MountainClimbersRepCounter();
      final t0 = DateTime(2026, 12, 26, 14, 30);

      counter.update(leftKneeAngle: 82, rightKneeAngle: 170, timestamp: t0);
      counter.update(
        leftKneeAngle: 78,
        rightKneeAngle: 170,
        timestamp: t0.add(const Duration(milliseconds: 80)),
      );
      expect(counter.snapshot.repCount, 1);

      final lost = counter.update(
        leftKneeAngle: null,
        rightKneeAngle: double.nan,
        timestamp: t0.add(const Duration(milliseconds: 300)),
      );
      expect(lost.repCount, 1);
      expect(lost.isTracking, isFalse);
      expect(lost.feedback, MountainClimbersFeedback.noPerson);

      counter.update(
        leftKneeAngle: 165,
        rightKneeAngle: 82,
        timestamp: t0.add(const Duration(milliseconds: 600)),
      );
      final recovered = counter.update(
        leftKneeAngle: 168,
        rightKneeAngle: 76,
        timestamp: t0.add(const Duration(milliseconds: 680)),
      );
      expect(recovered.isTracking, isTrue);
      expect(recovered.repCount, 2);
      expect(recovered.lastLeg, BodySide.right);
    });

    test('extractSignals reads left and right hip-knee-ankle angles', () {
      final pose = PoseDetectionResult(
        landmarks: {
          PoseJoint.leftHip: _pt(PoseJoint.leftHip, 100, 100),
          PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 100, 200),
          PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 200, 200), // 90°
          PoseJoint.rightHip: _pt(PoseJoint.rightHip, 100, 100),
          PoseJoint.rightKnee: _pt(PoseJoint.rightKnee, 200, 100),
          PoseJoint.rightAnkle: _pt(PoseJoint.rightAnkle, 300, 100), // 180°
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 0,
        isMirrored: false,
        swapDimensionsForRotation: false,
      );

      final signals = MountainClimbersRepCounter.extractSignals(pose);
      expect(signals, isNotNull);
      expect(signals!.leftKneeAngle, closeTo(90.0, 1e-6));
      expect(signals.rightKneeAngle, closeTo(180.0, 1e-6));
    });

    test('reset clears count, phases, lastLeg, and feedback', () {
      final counter = MountainClimbersRepCounter();
      counter.update(leftKneeAngle: 80, rightKneeAngle: 170);
      counter.update(leftKneeAngle: 75, rightKneeAngle: 170);
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.leftPhase, MountainClimbersLegPhase.extended);
      expect(counter.snapshot.rightPhase, MountainClimbersLegPhase.extended);
      expect(counter.snapshot.lastLeg, isNull);
      expect(counter.snapshot.feedback, MountainClimbersFeedback.ready);
      expect(counter.snapshot.isTracking, isFalse);
    });
  });
}
