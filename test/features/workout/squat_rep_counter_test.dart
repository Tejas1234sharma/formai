import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/squat_state.dart';
import 'package:form_ai/features/workout/domain/usecases/angle_smoother.dart';
import 'package:form_ai/features/workout/domain/usecases/squat_rep_counter.dart';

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

void _feed(SquatRepCounter counter, List<double?> angles) {
  for (final angle in angles) {
    counter.update(angle);
  }
}

void main() {
  group('AngleSmoother', () {
    test('initializes with first valid sample and smooths subsequent ones', () {
      final smoother = AngleSmoother(alpha: 0.5);
      expect(smoother.value, isNull);
      expect(smoother.add(160), closeTo(160, 1e-6));
      expect(smoother.add(120), closeTo(140, 1e-6));
      expect(smoother.add(100), closeTo(120, 1e-6));
    });

    test('returns null without erasing state on null or non-finite input', () {
      final smoother = AngleSmoother(alpha: 0.5);
      smoother.add(150);
      expect(smoother.add(null), isNull);
      expect(smoother.add(double.nan), isNull);
      expect(smoother.value, closeTo(150, 1e-6));
    });

    test('reset clears smoothed value', () {
      final smoother = AngleSmoother(alpha: 0.5);
      smoother.add(140);
      smoother.reset();
      expect(smoother.value, isNull);
    });
  });

  group('SquatRepCounter', () {
    test('counts one complete squat rep through all four phases', () {
      final counter = SquatRepCounter();

      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.repCount, 0);

      // Stand -> descend
      _feed(counter, [170, 145, 142]);
      expect(counter.snapshot.phase, SquatPhase.descending);
      expect(counter.snapshot.feedback, SquatFeedback.goDeeper);
      expect(counter.snapshot.repCount, 0);

      // Reach proper depth (< 100°)
      _feed(counter, [95, 92]);
      expect(counter.snapshot.phase, SquatPhase.bottom);
      expect(counter.snapshot.feedback, SquatFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Ascend past hysteresis threshold (>= 112°)
      _feed(counter, [118, 128]);
      expect(counter.snapshot.phase, SquatPhase.ascending);
      expect(counter.snapshot.feedback, SquatFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Return to standing (>= 160°)
      _feed(counter, [162, 168]);
      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.feedback, SquatFeedback.repCounted);
      expect(counter.snapshot.repCount, 1);
    });

    test('counts multiple consecutive full reps accurately', () {
      final counter = SquatRepCounter();
      const oneRep = [
        170.0, 170.0, // standing
        140.0, 130.0, // descending
        95.0, 90.0, // bottom
        120.0, 140.0, // ascending
        165.0, 170.0, // standing (counted)
      ];

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 1);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 2);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 3);
    });

    test('does not count half squats and shows Go deeper cue', () {
      final counter = SquatRepCounter();

      // Descends only to 115° (above 100° full depth) and stands back up.
      _feed(counter, [170, 142, 130, 115, 115, 135, 162, 168]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.feedback, SquatFeedback.goDeeper);
    });

    test('ignores single-frame spike below bottom threshold', () {
      final counter = SquatRepCounter();

      _feed(counter, [170, 140, 135, 92, 130, 165, 170]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.feedback, SquatFeedback.goDeeper);
    });

    test('hysteresis prevents jitter near standing and bottom thresholds', () {
      final counter = SquatRepCounter();

      // Oscillate around 160° (standing threshold) — must stay standing.
      _feed(counter, [162, 158, 161, 156, 159, 160, 154, 163, 150, 162]);
      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.repCount, 0);

      // Move into bottom.
      _feed(counter, [140, 130, 95, 92]);
      expect(counter.snapshot.phase, SquatPhase.bottom);

      // Oscillate around 100° (bottom threshold) — must stay in bottom.
      _feed(counter, [102, 98, 108, 97, 110, 99, 105, 96]);
      expect(counter.snapshot.phase, SquatPhase.bottom);
      expect(counter.snapshot.repCount, 0);

      // Clean finish counts exactly 1 rep, never double-counts.
      _feed(counter, [120, 135, 162, 168, 155, 166, 158, 170]);
      expect(counter.snapshot.repCount, 1);
    });

    test('handles missing angles (out of frame) without losing count', () {
      final counter = SquatRepCounter();

      // Complete 1 rep.
      _feed(counter, [170, 140, 130, 95, 90, 120, 140, 165, 170]);
      expect(counter.snapshot.repCount, 1);

      // Start second rep, reach bottom, then step out of frame.
      _feed(counter, [140, 130, 95, 90, null, null, null]);
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.phase, SquatPhase.bottom);
      expect(counter.snapshot.isTracking, isFalse);
      expect(counter.snapshot.feedback, SquatFeedback.noPerson);

      // Re-enter frame and finish second rep.
      _feed(counter, [120, 135, 165, 170]);
      expect(counter.snapshot.isTracking, isTrue);
      expect(counter.snapshot.repCount, 2);
      expect(counter.snapshot.feedback, SquatFeedback.repCounted);
    });

    test('re-dropping to bottom from ascending finishes only once', () {
      final counter = SquatRepCounter();

      _feed(counter, [
        170, 140, 130, // descending
        95, 90, // bottom
        120, 130, // ascending (not standing yet)
        95, 92, // dropped back to bottom
        120, 140, // ascending again
        165, 170, // standing -> exactly 1 rep
      ]);

      expect(counter.snapshot.repCount, 1);
    });

    test('ignores glitch cycles faster than minRepDuration', () {
      final counter = SquatRepCounter(
        minRepDuration: const Duration(milliseconds: 700),
      );
      final t0 = DateTime(2026, 12, 20, 17, 0);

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

      // Real paced rep (1200ms total) -> counted.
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

    test('reset clears count, phase, feedback, and last angle', () {
      final counter = SquatRepCounter();

      _feed(counter, [170, 140, 130, 95, 90, 120, 140, 165, 170]);
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, SquatPhase.standing);
      expect(counter.snapshot.feedback, SquatFeedback.ready);
      expect(counter.snapshot.kneeAngle, isNull);
      expect(counter.snapshot.isTracking, isFalse);
    });

    test(
      'extractKneeAngle averages both knees or falls back to available side',
      () {
        const imageMeta = (w: 480.0, h: 640.0);
        // Left knee = 90°, right knee = 180° -> average = 135°.
        final both = PoseDetectionResult(
          landmarks: {
            PoseJoint.leftHip: _pt(PoseJoint.leftHip, 0, 0),
            PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 0, 100),
            PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 100, 100),
            PoseJoint.rightHip: _pt(PoseJoint.rightHip, 0, 0),
            PoseJoint.rightKnee: _pt(PoseJoint.rightKnee, 0, 100),
            PoseJoint.rightAnkle: _pt(PoseJoint.rightAnkle, 0, 200),
          },
          imageWidth: imageMeta.w,
          imageHeight: imageMeta.h,
          rotationDegrees: 90,
          isMirrored: false,
          swapDimensionsForRotation: true,
        );
        expect(SquatRepCounter.extractKneeAngle(both), closeTo(135.0, 1e-6));

        // Only right knee visible -> falls back to 180°.
        final rightOnly = PoseDetectionResult(
          landmarks: {
            PoseJoint.rightHip: _pt(PoseJoint.rightHip, 0, 0),
            PoseJoint.rightKnee: _pt(PoseJoint.rightKnee, 0, 100),
            PoseJoint.rightAnkle: _pt(PoseJoint.rightAnkle, 0, 200),
          },
          imageWidth: imageMeta.w,
          imageHeight: imageMeta.h,
          rotationDegrees: 90,
          isMirrored: false,
          swapDimensionsForRotation: true,
        );
        expect(
          SquatRepCounter.extractKneeAngle(rightOnly),
          closeTo(180.0, 1e-6),
        );

        // Neither visible -> returns null.
        const empty = PoseDetectionResult(
          landmarks: {},
          imageWidth: 480,
          imageHeight: 640,
          rotationDegrees: 90,
          isMirrored: false,
          swapDimensionsForRotation: true,
        );
        expect(SquatRepCounter.extractKneeAngle(empty), isNull);
      },
    );
  });
}
