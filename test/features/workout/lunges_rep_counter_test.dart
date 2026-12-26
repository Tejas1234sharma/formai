import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/body_side.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/lunges_state.dart';
import 'package:form_ai/features/workout/domain/usecases/lunges_rep_counter.dart';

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

void _feed(LungesRepCounter counter, List<double?> angles) {
  for (final angle in angles) {
    counter.update(angle);
  }
}

void main() {
  group('LungesRepCounter', () {
    test('counts one complete lunge rep through standing -> bottom -> standing', () {
      final counter = LungesRepCounter();

      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.repCount, 0);

      // Stand -> descend (<= 148° for 2 frames)
      _feed(counter, [170, 145, 140]);
      expect(counter.snapshot.phase, LungesPhase.descending);
      expect(counter.snapshot.feedback, LungesFeedback.goDeeper);
      expect(counter.snapshot.repCount, 0);

      // Reach bottom (<= 100° for 2 frames)
      _feed(counter, [100, 95]);
      expect(counter.snapshot.phase, LungesPhase.bottom);
      expect(counter.snapshot.feedback, LungesFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Ascend past hysteresis threshold (>= 112° for 2 frames)
      _feed(counter, [115, 128]);
      expect(counter.snapshot.phase, LungesPhase.ascending);
      expect(counter.snapshot.feedback, LungesFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Return to standing (>= 160° for 2 frames)
      _feed(counter, [160, 168]);
      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.feedback, LungesFeedback.repCounted);
      expect(counter.snapshot.repCount, 1);
    });

    test('counts multiple consecutive full lunge reps accurately', () {
      final counter = LungesRepCounter();
      const oneRep = [
        170.0, 170.0, // standing
        142.0, 132.0, // descending
        98.0, 92.0, // bottom
        120.0, 140.0, // ascending
        162.0, 170.0, // standing (counted)
      ];

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 1);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 2);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 3);
    });

    test('rejects half-reps and emits Go deeper cue', () {
      final counter = LungesRepCounter();

      // Descends only to 112° (above 100° bottom threshold) and stands up.
      _feed(counter, [170, 142, 130, 112, 112, 138, 162, 168]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.feedback, LungesFeedback.goDeeper);
    });

    test('debounces single-frame spikes across thresholds', () {
      final counter = LungesRepCounter();

      // Single frame at 90° does not confirm bottom phase.
      _feed(counter, [170, 142, 135, 90, 135, 165, 170]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.feedback, LungesFeedback.goDeeper);
    });

    test('hysteresis prevents jitter near standing and bottom thresholds', () {
      final counter = LungesRepCounter();

      // Oscillate near 160° -> stays standing.
      _feed(counter, [162, 158, 161, 156, 159, 160, 154, 163, 150, 162]);
      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.repCount, 0);

      // Reach bottom.
      _feed(counter, [140, 130, 96, 92]);
      expect(counter.snapshot.phase, LungesPhase.bottom);

      // Oscillate near 100° -> stays in bottom.
      _feed(counter, [104, 96, 108, 97, 110, 99, 105, 95]);
      expect(counter.snapshot.phase, LungesPhase.bottom);
      expect(counter.snapshot.repCount, 0);

      // Clean stand finishes exactly 1 rep.
      _feed(counter, [120, 135, 162, 168, 155, 166, 158, 170]);
      expect(counter.snapshot.repCount, 1);
    });

    test('missing or non-finite landmarks pause counting safely without losing state', () {
      final counter = LungesRepCounter();

      // Complete 1 rep.
      _feed(counter, [170, 140, 130, 95, 90, 120, 140, 165, 170]);
      expect(counter.snapshot.repCount, 1);

      // Start second rep, reach bottom, then lose landmarks.
      _feed(counter, [140, 130, 95, 90, null, double.nan, null]);
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.phase, LungesPhase.bottom);
      expect(counter.snapshot.isTracking, isFalse);
      expect(counter.snapshot.feedback, LungesFeedback.noPerson);

      // Recover landmarks and finish second rep.
      _feed(counter, [120, 135, 165, 170]);
      expect(counter.snapshot.isTracking, isTrue);
      expect(counter.snapshot.repCount, 2);
      expect(counter.snapshot.feedback, LungesFeedback.repCounted);
    });

    test('isInPosition=false cancels active cycle while preserving rep count', () {
      final counter = LungesRepCounter();

      _feed(counter, [170, 140, 130, 95, 90, 120, 140, 165, 170]);
      expect(counter.snapshot.repCount, 1);

      _feed(counter, [140, 130, 95, 90]);
      expect(counter.snapshot.phase, LungesPhase.bottom);

      final cancelled = counter.update(null, isInPosition: false);
      expect(cancelled.repCount, 1);
      expect(cancelled.phase, LungesPhase.standing);
      expect(cancelled.isTracking, isFalse);
      expect(cancelled.feedback, LungesFeedback.notInPosition);
    });

    test('selectBestLeg picks the better-visible side (higher average confidence)', () {
      // Left leg: 90°, confidence 0.65
      // Right leg: 180°, confidence 0.92 -> should select right!
      final pose = PoseDetectionResult(
        landmarks: {
          PoseJoint.leftHip: _pt(PoseJoint.leftHip, 0, 0, likelihood: 0.65),
          PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 0, 100, likelihood: 0.65),
          PoseJoint.leftAnkle: _pt(
            PoseJoint.leftAnkle,
            100,
            100,
            likelihood: 0.65,
          ),
          PoseJoint.rightHip: _pt(PoseJoint.rightHip, 0, 0, likelihood: 0.92),
          PoseJoint.rightKnee: _pt(
            PoseJoint.rightKnee,
            0,
            100,
            likelihood: 0.92,
          ),
          PoseJoint.rightAnkle: _pt(
            PoseJoint.rightAnkle,
            0,
            200,
            likelihood: 0.92,
          ),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 90,
        isMirrored: false,
        swapDimensionsForRotation: true,
      );

      final reading = LungesRepCounter.selectBestLeg(pose);
      expect(reading.side, BodySide.right);
      expect(reading.angle, closeTo(180.0, 1e-6));
      expect(
        LungesRepCounter.extractFrontKneeAngle(pose),
        closeTo(180.0, 1e-6),
      );
    });

    test('selectBestLeg returns null when both legs are below minConfidence', () {
      final pose = PoseDetectionResult(
        landmarks: {
          PoseJoint.leftHip: _pt(PoseJoint.leftHip, 0, 0, likelihood: 0.30),
          PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 0, 100, likelihood: 0.30),
          PoseJoint.leftAnkle: _pt(
            PoseJoint.leftAnkle,
            100,
            100,
            likelihood: 0.30,
          ),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 90,
        isMirrored: false,
        swapDimensionsForRotation: true,
      );

      expect(LungesRepCounter.extractFrontKneeAngle(pose), isNull);
    });

    test('ignores glitch cycles faster than minRepDuration', () {
      final counter = LungesRepCounter(
        minRepDuration: const Duration(milliseconds: 600),
      );
      final t0 = DateTime(2026, 12, 26, 12, 0);

      // Too fast (400ms total) -> ignored.
      counter.update(170, timestamp: t0);
      counter.update(140, timestamp: t0.add(const Duration(milliseconds: 50)));
      counter.update(120, timestamp: t0.add(const Duration(milliseconds: 100)));
      counter.update(95, timestamp: t0.add(const Duration(milliseconds: 150)));
      counter.update(90, timestamp: t0.add(const Duration(milliseconds: 200)));
      counter.update(120, timestamp: t0.add(const Duration(milliseconds: 250)));
      counter.update(140, timestamp: t0.add(const Duration(milliseconds: 300)));
      counter.update(165, timestamp: t0.add(const Duration(milliseconds: 350)));
      counter.update(170, timestamp: t0.add(const Duration(milliseconds: 400)));
      expect(counter.snapshot.repCount, 0);

      // Normal rep (1200ms total) -> counted.
      final t1 = t0.add(const Duration(seconds: 2));
      counter.update(140, timestamp: t1);
      counter.update(120, timestamp: t1.add(const Duration(milliseconds: 150)));
      counter.update(95, timestamp: t1.add(const Duration(milliseconds: 450)));
      counter.update(90, timestamp: t1.add(const Duration(milliseconds: 600)));
      counter.update(120, timestamp: t1.add(const Duration(milliseconds: 850)));
      counter.update(140, timestamp: t1.add(const Duration(milliseconds: 1000)));
      counter.update(165, timestamp: t1.add(const Duration(milliseconds: 1200)));
      counter.update(170, timestamp: t1.add(const Duration(milliseconds: 1350)));
      expect(counter.snapshot.repCount, 1);
    });

    test('reset clears rep count, phase, feedback, side, and angle', () {
      final counter = LungesRepCounter();
      counter.update(170, activeSide: BodySide.left);
      _feed(counter, [140, 130, 95, 90, 120, 140, 165, 170]);
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, LungesPhase.standing);
      expect(counter.snapshot.feedback, LungesFeedback.ready);
      expect(counter.snapshot.frontKneeAngle, isNull);
      expect(counter.snapshot.activeSide, isNull);
      expect(counter.snapshot.isTracking, isFalse);
    });
  });
}
