import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/push_up_state.dart';
import 'package:form_ai/features/workout/domain/usecases/angle_smoother.dart';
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

    test('AdaptiveAngleSmoother stays gentle on jitter and snappy on fast reps', () {
      final smoother = AdaptiveAngleSmoother(
        minAlpha: 0.35,
        maxAlpha: 0.85,
        lowDeltaDegrees: 8.0,
        highDeltaDegrees: 25.0,
      );
      expect(smoother.add(160), closeTo(160, 1e-6));

      // Small 4° jitter uses minAlpha (0.35) -> 160 + 0.35*(-4) = 158.6.
      expect(smoother.add(156), closeTo(158.6, 1e-6));

      // Large fast drop (158.6 -> 88.6 = 70° delta >= 25°) uses maxAlpha (0.85).
      final fast = smoother.add(88.6)!;
      expect(fast, closeTo(0.85 * 88.6 + 0.15 * 158.6, 1e-6));
    });

    test('bottomConfirmationFrames = 1 catches brief bottom at low FPS', () {
      final counter = PushUpRepCounter(
        confirmationFrames: 2,
        bottomConfirmationFrames: 1,
      );

      // Single frame below 90° (84°) enters bottom immediately.
      _feed(counter, [170, 140, 130, 84, 115, 130, 165, 170]);

      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.feedback, PushUpFeedback.repCounted);
    });

    test('lowConfidence pauses counting and shows Move closer / side view', () {
      final counter = PushUpRepCounter();

      _feed(counter, [170, 140, 125, 86, 82, 112, 138, 164, 170]);
      expect(counter.snapshot.repCount, 1);

      final paused = counter.update(null, lowConfidence: true);
      expect(paused.repCount, 1);
      expect(paused.feedback, PushUpFeedback.lowConfidence);
      expect(paused.feedback.label, 'Move closer / side view');
    });

    test('logs min/max elbow angles per attempt via onAttemptComplete', () {
      final logs = <PushUpAttemptLog>[];
      final counter = PushUpRepCounter(
        bottomConfirmationFrames: 1,
        onAttemptComplete: logs.add,
      );

      // Attempt 1: valid full rep.
      _feed(counter, [172, 140, 125, 83, 120, 140, 165, 170]);
      // Attempt 2: half rep (only reaches 102°).
      _feed(counter, [140, 120, 102, 130, 165, 170]);

      expect(logs, hasLength(2));
      expect(logs[0].counted, isTrue);
      expect(logs[0].reason, 'counted');
      expect(logs[0].minElbowAngle, closeTo(83.0, 1e-6));
      expect(logs[0].maxElbowAngle, closeTo(172.0, 1e-6));

      expect(logs[1].counted, isFalse);
      expect(logs[1].reason, 'halfRep');
      expect(logs[1].minElbowAngle, closeTo(102.0, 1e-6));
    });

    test('selectBestArm picks higher-confidence side and keeps raw angles', () {
      final pose = PoseDetectionResult(
        landmarks: {
          // Left arm low confidence (0.40) -> angle 180°.
          PoseJoint.leftShoulder: _pt(
            PoseJoint.leftShoulder,
            0,
            0,
            likelihood: 0.40,
          ),
          PoseJoint.leftElbow: _pt(
            PoseJoint.leftElbow,
            0,
            100,
            likelihood: 0.40,
          ),
          PoseJoint.leftWrist: _pt(
            PoseJoint.leftWrist,
            0,
            200,
            likelihood: 0.40,
          ),
          // Right arm strong confidence (0.90) -> angle 90°.
          PoseJoint.rightShoulder: _pt(
            PoseJoint.rightShoulder,
            0,
            0,
            likelihood: 0.90,
          ),
          PoseJoint.rightElbow: _pt(
            PoseJoint.rightElbow,
            0,
            100,
            likelihood: 0.90,
          ),
          PoseJoint.rightWrist: _pt(
            PoseJoint.rightWrist,
            100,
            100,
            likelihood: 0.90,
          ),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 90,
        isMirrored: false,
        swapDimensionsForRotation: true,
      );

      final result = PushUpRepCounter.selectBestArm(pose, minConfidence: 0.55);
      expect(result.side, 'R');
      expect(result.angle, closeTo(90.0, 1e-6));
      expect(result.leftElbowAngle, closeTo(180.0, 1e-6));
      expect(result.rightElbowAngle, closeTo(90.0, 1e-6));
    });
  });
}
