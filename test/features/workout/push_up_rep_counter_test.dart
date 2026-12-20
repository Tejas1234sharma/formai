import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/push_up_state.dart';
import 'package:form_ai/features/workout/domain/usecases/push_up_rep_counter.dart';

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

void _feed(PushUpRepCounter counter, List<double?> angles) {
  for (final angle in angles) {
    counter.update(angle);
  }
}

void main() {
  group('PushUpRepCounter', () {
    test('counts one complete push-up rep through all four phases', () {
      final counter = PushUpRepCounter();

      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.repCount, 0);

      // Up -> descending (<= 145°)
      _feed(counter, [170, 142, 135]);
      expect(counter.snapshot.phase, PushUpPhase.descending);
      expect(counter.snapshot.feedback, PushUpFeedback.goLower);
      expect(counter.snapshot.repCount, 0);

      // Reach proper depth (< 90°)
      _feed(counter, [85, 82]);
      expect(counter.snapshot.phase, PushUpPhase.bottom);
      expect(counter.snapshot.feedback, PushUpFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Ascend past hysteresis threshold (>= 105°)
      _feed(counter, [110, 125]);
      expect(counter.snapshot.phase, PushUpPhase.ascending);
      expect(counter.snapshot.feedback, PushUpFeedback.goodDepth);
      expect(counter.snapshot.repCount, 0);

      // Return to arms extended (>= 160°)
      _feed(counter, [162, 168]);
      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.feedback, PushUpFeedback.repCounted);
      expect(counter.snapshot.repCount, 1);
    });

    test('counts multiple consecutive full reps accurately', () {
      final counter = PushUpRepCounter();
      const oneRep = [
        170.0, 170.0, // up
        140.0, 125.0, // descending
        86.0, 82.0, // bottom
        112.0, 138.0, // ascending
        164.0, 170.0, // up (counted)
      ];

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 1);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 2);

      _feed(counter, oneRep);
      expect(counter.snapshot.repCount, 3);
    });

    test('does not count half push-ups and shows Go lower cue', () {
      final counter = PushUpRepCounter();

      // Lowers only to 102° (above 90° full depth) and pushes back up.
      _feed(counter, [170, 140, 120, 102, 102, 130, 162, 168]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.feedback, PushUpFeedback.goLower);
    });

    test('ignores single-frame spike below bottom threshold', () {
      final counter = PushUpRepCounter();

      _feed(counter, [170, 140, 130, 82, 125, 165, 170]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.feedback, PushUpFeedback.goLower);
    });

    test('hysteresis prevents jitter near up and bottom thresholds', () {
      final counter = PushUpRepCounter();

      // Oscillate around 160° (up threshold) — must stay up.
      _feed(counter, [162, 158, 160, 152, 159, 148, 163, 150, 165]);
      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.repCount, 0);

      // Enter bottom.
      _feed(counter, [140, 125, 85, 82]);
      expect(counter.snapshot.phase, PushUpPhase.bottom);

      // Oscillate around 90° (bottom threshold) — must stay in bottom.
      _feed(counter, [92, 88, 100, 87, 104, 89, 98, 86]);
      expect(counter.snapshot.phase, PushUpPhase.bottom);
      expect(counter.snapshot.repCount, 0);

      // Clean finish counts exactly 1 rep, never double-counts.
      _feed(counter, [115, 135, 162, 168, 154, 166, 158, 170]);
      expect(counter.snapshot.repCount, 1);
    });

    test('handles missing angles (out of frame) without losing count', () {
      final counter = PushUpRepCounter();

      // Complete 1 rep.
      _feed(counter, [170, 140, 125, 86, 82, 112, 138, 164, 170]);
      expect(counter.snapshot.repCount, 1);

      // Start second rep, reach bottom, then step out of frame.
      _feed(counter, [140, 125, 86, 82, null, null, null]);
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.phase, PushUpPhase.bottom);
      expect(counter.snapshot.isTracking, isFalse);
      expect(counter.snapshot.feedback, PushUpFeedback.noPerson);

      // Return to frame and complete second rep.
      _feed(counter, [112, 138, 164, 170]);
      expect(counter.snapshot.isTracking, isTrue);
      expect(counter.snapshot.repCount, 2);
      expect(counter.snapshot.feedback, PushUpFeedback.repCounted);
    });

    test('re-dropping to bottom from ascending counts only once', () {
      final counter = PushUpRepCounter();

      _feed(counter, [
        170, 140, 125, // descending
        86, 82, // bottom
        112, 125, // ascending (not locked out yet)
        85, 82, // dropped back to bottom
        115, 140, // ascending again
        165, 170, // up -> exactly 1 rep
      ]);

      expect(counter.snapshot.repCount, 1);
    });

    test('blocks standing posture and cancels mid-rep without losing count', () {
      final counter = PushUpRepCounter();

      // Complete 1 real rep in push-up position.
      _feed(counter, [170, 140, 125, 86, 82, 112, 138, 164, 170]);
      expect(counter.snapshot.repCount, 1);

      // Start second rep, reach bottom, then stand up (isInPosition: false).
      _feed(counter, [140, 125, 86, 82]);
      expect(counter.snapshot.phase, PushUpPhase.bottom);

      final snap = counter.update(170, isInPosition: false);
      expect(snap.repCount, 1);
      expect(snap.phase, PushUpPhase.up);
      expect(snap.feedback, PushUpFeedback.notInPosition);

      // Arm bends while still standing must never count reps.
      for (final angle in [170.0, 140.0, 120.0, 80.0, 80.0, 120.0, 170.0]) {
        counter.update(angle, isInPosition: false);
      }
      expect(counter.snapshot.repCount, 1);
    });

    test('ignores glitch cycles faster than minRepDuration', () {
      final counter = PushUpRepCounter(
        minRepDuration: const Duration(milliseconds: 700),
      );
      final t0 = DateTime(2026, 12, 20, 17, 0);

      // Too fast (300ms total) -> ignored.
      counter.update(170, timestamp: t0);
      counter.update(140, timestamp: t0.add(const Duration(milliseconds: 50)));
      counter.update(120, timestamp: t0.add(const Duration(milliseconds: 100)));
      counter.update(85, timestamp: t0.add(const Duration(milliseconds: 150)));
      counter.update(82, timestamp: t0.add(const Duration(milliseconds: 200)));
      counter.update(120, timestamp: t0.add(const Duration(milliseconds: 250)));
      counter.update(130, timestamp: t0.add(const Duration(milliseconds: 300)));
      counter.update(165, timestamp: t0.add(const Duration(milliseconds: 350)));
      counter.update(170, timestamp: t0.add(const Duration(milliseconds: 400)));
      expect(counter.snapshot.repCount, 0);

      // Real paced rep (1200ms total) -> counted.
      final t1 = t0.add(const Duration(seconds: 2));
      counter.update(140, timestamp: t1);
      counter.update(120, timestamp: t1.add(const Duration(milliseconds: 150)));
      counter.update(85, timestamp: t1.add(const Duration(milliseconds: 450)));
      counter.update(82, timestamp: t1.add(const Duration(milliseconds: 600)));
      counter.update(120, timestamp: t1.add(const Duration(milliseconds: 850)));
      counter.update(140, timestamp: t1.add(const Duration(milliseconds: 1000)));
      counter.update(165, timestamp: t1.add(const Duration(milliseconds: 1200)));
      counter.update(170, timestamp: t1.add(const Duration(milliseconds: 1350)));
      expect(counter.snapshot.repCount, 1);
    });

    test('reset clears count, phase, feedback, and last angle', () {
      final counter = PushUpRepCounter();

      _feed(counter, [170, 140, 125, 86, 82, 112, 138, 164, 170]);
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, PushUpPhase.up);
      expect(counter.snapshot.feedback, PushUpFeedback.ready);
      expect(counter.snapshot.elbowAngle, isNull);
      expect(counter.snapshot.isTracking, isFalse);
    });

    test(
      'extractElbowAngle averages both elbows or falls back to available side',
      () {
        // Left elbow = 90°, right elbow = 180° -> average = 135°.
        final both = PoseDetectionResult(
          landmarks: {
            PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 0, 0),
            PoseJoint.leftElbow: _pt(PoseJoint.leftElbow, 0, 100),
            PoseJoint.leftWrist: _pt(PoseJoint.leftWrist, 100, 100),
            PoseJoint.rightShoulder: _pt(PoseJoint.rightShoulder, 0, 0),
            PoseJoint.rightElbow: _pt(PoseJoint.rightElbow, 0, 100),
            PoseJoint.rightWrist: _pt(PoseJoint.rightWrist, 0, 200),
          },
          imageWidth: 480,
          imageHeight: 640,
          rotationDegrees: 90,
          isMirrored: false,
          swapDimensionsForRotation: true,
        );
        expect(PushUpRepCounter.extractElbowAngle(both), closeTo(135.0, 1e-6));

        // Only left elbow visible -> falls back to 90°.
        final leftOnly = PoseDetectionResult(
          landmarks: {
            PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 0, 0),
            PoseJoint.leftElbow: _pt(PoseJoint.leftElbow, 0, 100),
            PoseJoint.leftWrist: _pt(PoseJoint.leftWrist, 100, 100),
          },
          imageWidth: 480,
          imageHeight: 640,
          rotationDegrees: 90,
          isMirrored: false,
          swapDimensionsForRotation: true,
        );
        expect(
          PushUpRepCounter.extractElbowAngle(leftOnly),
          closeTo(90.0, 1e-6),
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
        expect(PushUpRepCounter.extractElbowAngle(empty), isNull);
      },
    );
  });
}
