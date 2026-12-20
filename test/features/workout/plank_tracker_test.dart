import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/plank_state.dart';
import 'package:form_ai/features/workout/domain/usecases/plank_tracker.dart';
import 'package:form_ai/features/workout/domain/usecases/pose_posture_helper.dart';

PoseLandmarkPoint _pt(
  PoseJoint joint,
  double x,
  double y, {
  double likelihood = 0.9,
}) {
  return PoseLandmarkPoint(
    joint: joint,
    x: x,
    y: y,
    z: 0,
    likelihood: likelihood,
  );
}

PoseDetectionResult _pose(Map<PoseJoint, PoseLandmarkPoint> landmarks) {
  return PoseDetectionResult(
    landmarks: landmarks,
    imageWidth: 480,
    imageHeight: 640,
    rotationDegrees: 90,
    isMirrored: false,
    swapDimensionsForRotation: true,
  );
}

void main() {
  group('PlankTracker', () {
    test('starts timer only after confirming good form (< 10° deviation)', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      // Single good frame is not confirmed yet (confirmationFrames = 2).
      final first = tracker.update(alignmentAngle: 176, timestamp: t0);
      expect(first.isRunning, isFalse);
      expect(first.elapsed, Duration.zero);

      // Second consecutive good frame enters goodForm and starts clock at t1.
      final t1 = t0.add(const Duration(milliseconds: 500));
      final second = tracker.update(alignmentAngle: 175, timestamp: t1);
      expect(second.isRunning, isTrue);
      expect(second.feedback, PlankFeedback.goodForm);
      expect(second.elapsed, Duration.zero);

      // Subsequent good frame accumulates time.
      final t2 = t1.add(const Duration(seconds: 3));
      final third = tracker.update(alignmentAngle: 177, timestamp: t2);
      expect(third.isRunning, isTrue);
      expect(third.elapsed, const Duration(seconds: 3));
      expect(third.deviationDegrees, closeTo(3.0, 1e-6));
    });

    test('pauses with Hips too high feedback and resumes preserving time', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      tracker.update(alignmentAngle: 178, timestamp: t0);
      tracker.update(
        alignmentAngle: 178,
        timestamp: t0.add(const Duration(milliseconds: 100)),
      );
      tracker.update(
        alignmentAngle: 176,
        timestamp: t0.add(const Duration(milliseconds: 2100)),
      );
      expect(tracker.snapshot.elapsed, const Duration(seconds: 2));

      // Pike breaks alignment (angle 160°, deviation 20° >= 13°).
      tracker.update(
        alignmentAngle: 160,
        direction: PlankHipDirection.hipsTooHigh,
        timestamp: t0.add(const Duration(milliseconds: 2200)),
      );
      final paused = tracker.update(
        alignmentAngle: 158,
        direction: PlankHipDirection.hipsTooHigh,
        timestamp: t0.add(const Duration(milliseconds: 2300)),
      );
      expect(paused.isRunning, isFalse);
      expect(paused.feedback, PlankFeedback.hipsTooHigh);
      final pausedElapsed = paused.elapsed;

      // Time passes while paused — must NOT accumulate.
      final stillPaused = tracker.update(
        alignmentAngle: 158,
        direction: PlankHipDirection.hipsTooHigh,
        timestamp: t0.add(const Duration(seconds: 10)),
      );
      expect(stillPaused.elapsed, pausedElapsed);

      // Recover good form -> timer resumes from pausedElapsed.
      tracker.update(
        alignmentAngle: 175,
        timestamp: t0.add(const Duration(seconds: 11)),
      );
      tracker.update(
        alignmentAngle: 176,
        timestamp: t0.add(const Duration(milliseconds: 11100)),
      );
      final resumed = tracker.update(
        alignmentAngle: 176,
        timestamp: t0.add(const Duration(milliseconds: 13100)),
      );
      expect(resumed.isRunning, isTrue);
      expect(resumed.feedback, PlankFeedback.goodForm);
      expect(resumed.elapsed, pausedElapsed + const Duration(seconds: 2));
    });

    test('pauses with Hips too low feedback on hip sag', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      tracker.update(alignmentAngle: 176, timestamp: t0);
      tracker.update(
        alignmentAngle: 176,
        timestamp: t0.add(const Duration(milliseconds: 100)),
      );

      tracker.update(
        alignmentAngle: 162,
        direction: PlankHipDirection.hipsTooLow,
        timestamp: t0.add(const Duration(milliseconds: 200)),
      );
      final sag = tracker.update(
        alignmentAngle: 160,
        direction: PlankHipDirection.hipsTooLow,
        timestamp: t0.add(const Duration(milliseconds: 300)),
      );
      expect(sag.isRunning, isFalse);
      expect(sag.feedback, PlankFeedback.hipsTooLow);
    });

    test('hysteresis prevents pause flicker around 170 degrees (10° off)', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      // Enter good form (< 10° deviation).
      tracker.update(alignmentAngle: 175, timestamp: t0);
      tracker.update(
        alignmentAngle: 175,
        timestamp: t0.add(const Duration(milliseconds: 100)),
      );
      expect(tracker.snapshot.isRunning, isTrue);

      // Wobble between 168° (12° off) and 172° (8° off) — inside 13° break deadband.
      final afterWobble1 = tracker.update(
        alignmentAngle: 168,
        direction: PlankHipDirection.hipsTooLow,
        timestamp: t0.add(const Duration(milliseconds: 200)),
      );
      final afterWobble2 = tracker.update(
        alignmentAngle: 169,
        direction: PlankHipDirection.hipsTooLow,
        timestamp: t0.add(const Duration(milliseconds: 300)),
      );
      expect(afterWobble1.isRunning, isTrue);
      expect(afterWobble2.isRunning, isTrue);
      expect(afterWobble2.feedback, PlankFeedback.goodForm);
    });

    test('pauses safely on missing angles and wrong posture without losing time', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      tracker.update(alignmentAngle: 178, timestamp: t0);
      tracker.update(
        alignmentAngle: 178,
        timestamp: t0.add(const Duration(milliseconds: 100)),
      );
      tracker.update(
        alignmentAngle: 178,
        timestamp: t0.add(const Duration(milliseconds: 4100)),
      );
      expect(tracker.snapshot.elapsed, const Duration(seconds: 4));

      // Missing angle (person out of frame).
      final missing = tracker.update(
        alignmentAngle: null,
        timestamp: t0.add(const Duration(seconds: 6)),
      );
      expect(missing.isRunning, isFalse);
      expect(missing.feedback, PlankFeedback.noPerson);
      expect(missing.elapsed, const Duration(seconds: 4));

      // Standing upright (isInPosition: false) even with straight 180° body.
      final standing = tracker.update(
        alignmentAngle: 180,
        isInPosition: false,
        timestamp: t0.add(const Duration(seconds: 8)),
      );
      expect(standing.isRunning, isFalse);
      expect(standing.feedback, PlankFeedback.notInPosition);
      expect(standing.elapsed, const Duration(seconds: 4));
    });

    test('reset clears elapsed time, running flag, feedback, and angles', () {
      final tracker = PlankTracker();
      final t0 = DateTime(2026, 12, 20, 17, 10);

      tracker.update(alignmentAngle: 178, timestamp: t0);
      tracker.update(
        alignmentAngle: 178,
        timestamp: t0.add(const Duration(milliseconds: 100)),
      );
      tracker.update(
        alignmentAngle: 178,
        timestamp: t0.add(const Duration(milliseconds: 3100)),
      );
      expect(tracker.snapshot.elapsed, const Duration(seconds: 3));

      tracker.reset();
      expect(tracker.snapshot.elapsed, Duration.zero);
      expect(tracker.snapshot.isRunning, isFalse);
      expect(tracker.snapshot.feedback, PlankFeedback.ready);
      expect(tracker.snapshot.alignmentAngle, isNull);
      expect(tracker.snapshot.deviationDegrees, isNull);
    });
  });

  group('PosePostureHelper.extractPlankAlignment', () {
    test('detects hipsTooLow when hip y is below shoulder-ankle line', () {
      // +y is downward: shoulder & ankle at y=200, hip sagging down to y=260.
      final sag = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 100, 200),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 200, 260),
        PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 300, 200),
      });

      final alignment = PosePostureHelper.extractPlankAlignment(sag);
      expect(alignment, isNotNull);
      expect(alignment!.direction, PlankHipDirection.hipsTooLow);
      expect(alignment.deviationDegrees, greaterThan(10));
      expect(PosePostureHelper.isPlankPosition(sag), isTrue);
    });

    test('detects hipsTooHigh when hip y is above shoulder-ankle line', () {
      // Facing opposite horizontal direction (ankle x < shoulder x).
      final pike = _pose({
        PoseJoint.rightShoulder: _pt(PoseJoint.rightShoulder, 300, 200),
        PoseJoint.rightHip: _pt(PoseJoint.rightHip, 200, 140),
        PoseJoint.rightAnkle: _pt(PoseJoint.rightAnkle, 100, 200),
      });

      final alignment = PosePostureHelper.extractPlankAlignment(pike);
      expect(alignment, isNotNull);
      expect(alignment!.direction, PlankHipDirection.hipsTooHigh);
      expect(alignment.deviationDegrees, greaterThan(10));
    });

    test('returns straight aligned angle for flat plank', () {
      final flat = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 100, 200),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 200, 200),
        PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 300, 200),
      });

      final alignment = PosePostureHelper.extractPlankAlignment(flat);
      expect(alignment, isNotNull);
      expect(alignment!.angleDegrees, closeTo(180.0, 1e-6));
      expect(alignment.deviationDegrees, closeTo(0.0, 1e-6));
      expect(alignment.direction, PlankHipDirection.aligned);
    });

    test('prefers higher-confidence side when gap exceeds threshold', () {
      final pose = _pose({
        // Left side high confidence (0.95): straight 180°.
        PoseJoint.leftShoulder: _pt(
          PoseJoint.leftShoulder,
          100,
          200,
          likelihood: 0.95,
        ),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 200, 200, likelihood: 0.95),
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          300,
          200,
          likelihood: 0.95,
        ),
        // Right side noisy (0.68): piked.
        PoseJoint.rightShoulder: _pt(
          PoseJoint.rightShoulder,
          100,
          200,
          likelihood: 0.68,
        ),
        PoseJoint.rightHip: _pt(
          PoseJoint.rightHip,
          200,
          120,
          likelihood: 0.68,
        ),
        PoseJoint.rightAnkle: _pt(
          PoseJoint.rightAnkle,
          300,
          200,
          likelihood: 0.68,
        ),
      });

      final alignment = PosePostureHelper.extractPlankAlignment(pose);
      expect(alignment, isNotNull);
      expect(alignment!.angleDegrees, closeTo(180.0, 1e-6));
      expect(alignment.direction, PlankHipDirection.aligned);
    });

    test('blocks standing straight posture even though body angle is 180°', () {
      final standing = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 200, 100),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 200, 250),
        PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 200, 420),
      });

      expect(PosePostureHelper.isPlankPosition(standing), isFalse);
    });
  });
}
