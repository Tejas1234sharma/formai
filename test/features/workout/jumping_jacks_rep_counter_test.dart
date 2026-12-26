import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/workout/domain/entities/jumping_jacks_state.dart';
import 'package:form_ai/features/workout/domain/usecases/jumping_jacks_rep_counter.dart';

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

void _feed(
  JumpingJacksRepCounter counter,
  List<({bool armsOpen, bool armsClosed, double spread})?> frames, {
  DateTime? start,
  Duration step = const Duration(milliseconds: 100),
}) {
  final t0 = start ?? DateTime(2026, 12, 26, 13, 0);
  for (var i = 0; i < frames.length; i++) {
    final f = frames[i];
    final ts = t0.add(step * i);
    if (f == null) {
      counter.update(
        armsOpen: null,
        armsClosed: null,
        ankleSpreadRatio: null,
        timestamp: ts,
      );
    } else {
      counter.update(
        armsOpen: f.armsOpen,
        armsClosed: f.armsClosed,
        ankleSpreadRatio: f.spread,
        timestamp: ts,
      );
    }
  }
}

const _closed = (armsOpen: false, armsClosed: true, spread: 0.55);
const _midOpen = (armsOpen: false, armsClosed: false, spread: 1.15);
const _open = (armsOpen: true, armsClosed: false, spread: 1.75);
const _midClose = (armsOpen: false, armsClosed: false, spread: 1.15);
const _armsOnly = (armsOpen: true, armsClosed: false, spread: 0.55);
const _legsOnly = (armsOpen: false, armsClosed: true, spread: 1.75);

void main() {
  group('JumpingJacksRepCounter', () {
    test('counts one complete rep: closed -> opening -> open -> closing -> closed', () {
      final counter = JumpingJacksRepCounter();
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.repCount, 0);

      // Start opening (2-frame debounce)
      _feed(counter, [_closed, _midOpen, _midOpen]);
      expect(counter.snapshot.phase, JumpingJacksPhase.opening);
      expect(counter.snapshot.repCount, 0);

      // Reach full open (both arms up AND ankles wide)
      _feed(
        counter,
        [_open, _open],
        start: DateTime(2026, 12, 26, 13, 0, 0, 300),
      );
      expect(counter.snapshot.phase, JumpingJacksPhase.open);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.goodForm);
      expect(counter.snapshot.repCount, 0);

      // Start closing
      _feed(
        counter,
        [_midClose, _midClose],
        start: DateTime(2026, 12, 26, 13, 0, 0, 500),
      );
      expect(counter.snapshot.phase, JumpingJacksPhase.closing);

      // Fully closed -> rep counted!
      _feed(
        counter,
        [_closed, _closed],
        start: DateTime(2026, 12, 26, 13, 0, 0, 800),
      );
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.repCounted);
      expect(counter.snapshot.repCount, 1);
    });

    test('counts fast consecutive jumping jacks at 1 rep per second', () {
      final counter = JumpingJacksRepCounter();
      // 1 rep = 10 frames @ 100ms = 1.0s per rep (10 FPS -> harder than live ~15 FPS).
      final oneFastRep = [
        _midOpen,
        _midOpen,
        _open,
        _open,
        _midClose,
        _midClose,
        _closed,
        _closed,
      ];

      var t = DateTime(2026, 12, 26, 13, 0);
      for (var rep = 1; rep <= 5; rep++) {
        _feed(
          counter,
          oneFastRep,
          start: t,
          step: const Duration(milliseconds: 120),
        );
        expect(counter.snapshot.repCount, rep, reason: 'Failed on fast rep $rep');
        t = t.add(const Duration(seconds: 1));
      }
    });

    test('rejects half-rep (arms up only, legs stay closed) with sync cue', () {
      final counter = JumpingJacksRepCounter();

      _feed(counter, [
        _closed,
        _armsOnly,
        _armsOnly,
        _armsOnly,
        _closed,
        _closed,
      ]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.armsUpLegsOut);
    });

    test('rejects half-rep (legs wide only, arms stay down) with sync cue', () {
      final counter = JumpingJacksRepCounter();

      _feed(counter, [
        _closed,
        _legsOnly,
        _legsOnly,
        _legsOnly,
        _closed,
        _closed,
      ]);

      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.armsUpLegsOut);
    });

    test('debounces single-frame open spike so jitter never counts a rep', () {
      final counter = JumpingJacksRepCounter();

      _feed(counter, [_closed, _open, _closed, _closed]);
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
    });

    test('hysteresis keeps state stable near open and closed thresholds', () {
      final counter = JumpingJacksRepCounter();

      // Hover near closed threshold (0.80) -> stays closed.
      _feed(counter, const [
        (armsOpen: false, armsClosed: true, spread: 0.78),
        (armsOpen: false, armsClosed: true, spread: 0.85),
        (armsOpen: false, armsClosed: true, spread: 0.75),
        (armsOpen: false, armsClosed: true, spread: 0.90),
        (armsOpen: false, armsClosed: true, spread: 0.70),
      ]);
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.repCount, 0);

      // Reach open cleanly.
      _feed(
        counter,
        [_open, _open],
        start: DateTime(2026, 12, 26, 13, 0, 1),
      );
      expect(counter.snapshot.phase, JumpingJacksPhase.open);

      // Oscillate slightly above closing deadband (1.30) -> stays open.
      _feed(
        counter,
        const [
          (armsOpen: true, armsClosed: false, spread: 1.55),
          (armsOpen: true, armsClosed: false, spread: 1.38),
          (armsOpen: true, armsClosed: false, spread: 1.60),
          (armsOpen: true, armsClosed: false, spread: 1.42),
        ],
        start: DateTime(2026, 12, 26, 13, 0, 1, 300),
      );
      expect(counter.snapshot.phase, JumpingJacksPhase.open);
      expect(counter.snapshot.repCount, 0);

      // Finish closing cleanly -> counts exactly 1 rep.
      _feed(
        counter,
        [_closed, _closed],
        start: DateTime(2026, 12, 26, 13, 0, 2),
      );
      expect(counter.snapshot.repCount, 1);
    });

    test('missing or non-finite landmarks pause safely without losing rep count', () {
      final counter = JumpingJacksRepCounter();

      // Complete 1 rep.
      _feed(counter, [_open, _open, _closed, _closed], step: const Duration(milliseconds: 200));
      expect(counter.snapshot.repCount, 1);

      // Reach open on rep 2, then lose landmarks.
      _feed(
        counter,
        [_open, _open, null, null],
        start: DateTime(2026, 12, 26, 13, 0, 2),
        step: const Duration(milliseconds: 200),
      );
      expect(counter.snapshot.repCount, 1);
      expect(counter.snapshot.phase, JumpingJacksPhase.open);
      expect(counter.snapshot.isTracking, isFalse);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.noPerson);

      // Recover and close -> counts rep 2.
      _feed(
        counter,
        [_closed, _closed],
        start: DateTime(2026, 12, 26, 13, 0, 3),
        step: const Duration(milliseconds: 200),
      );
      expect(counter.snapshot.isTracking, isTrue);
      expect(counter.snapshot.repCount, 2);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.repCounted);
    });

    test('extractSignals computes wrist clearance and ankle spread ratio accurately', () {
      // Shoulder width = 100 (x=190..290). Ankles open = 180 (ratio = 1.8).
      final openPose = PoseDetectionResult(
        landmarks: {
          PoseJoint.nose: _pt(PoseJoint.nose, 240, 120),
          PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 190, 180),
          PoseJoint.rightShoulder: _pt(PoseJoint.rightShoulder, 290, 180),
          PoseJoint.leftWrist: _pt(PoseJoint.leftWrist, 150, 70),
          PoseJoint.rightWrist: _pt(PoseJoint.rightWrist, 330, 70),
          PoseJoint.leftAnkle: _pt(PoseJoint.leftAnkle, 150, 500),
          PoseJoint.rightAnkle: _pt(PoseJoint.rightAnkle, 330, 500),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 0,
        isMirrored: false,
        swapDimensionsForRotation: false,
      );

      final openSig = JumpingJacksRepCounter.extractSignals(openPose);
      expect(openSig, isNotNull);
      expect(openSig!.armsOpen, isTrue);
      expect(openSig.armsClosed, isFalse);
      expect(openSig.ankleSpreadRatio, closeTo(1.8, 1e-6));

      // Low-confidence wrist -> returns null safely.
      final lowConfPose = PoseDetectionResult(
        landmarks: {
          ...openPose.landmarks,
          PoseJoint.leftWrist: _pt(
            PoseJoint.leftWrist,
            150,
            70,
            likelihood: 0.2,
          ),
        },
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 0,
        isMirrored: false,
        swapDimensionsForRotation: false,
      );
      expect(JumpingJacksRepCounter.extractSignals(lowConfPose), isNull);
    });

    test('reset clears rep count, phase, feedback, and telemetry', () {
      final counter = JumpingJacksRepCounter();
      _feed(counter, [_open, _open, _closed, _closed], step: const Duration(milliseconds: 200));
      expect(counter.snapshot.repCount, 1);

      counter.reset();
      expect(counter.snapshot.repCount, 0);
      expect(counter.snapshot.phase, JumpingJacksPhase.closed);
      expect(counter.snapshot.feedback, JumpingJacksFeedback.ready);
      expect(counter.snapshot.ankleSpreadRatio, isNull);
      expect(counter.snapshot.armsUp, isNull);
      expect(counter.snapshot.legsWide, isNull);
      expect(counter.snapshot.isTracking, isFalse);
    });
  });
}
