import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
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
  group('PosePostureHelper orientation', () {
    test('recognizes standing upright torso as squat-valid, not push-up', () {
      final standing = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 200, 150),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 205, 350),
      });

      final torsoAngle = PosePostureHelper.torsoAngleFromHorizontal(standing);
      expect(torsoAngle, greaterThan(80));
      expect(PosePostureHelper.isSquatPosition(standing), isTrue);
      expect(PosePostureHelper.isPushUpPosition(standing), isFalse);
    });

    test('recognizes horizontal torso as push-up-valid, not squat', () {
      final plank = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 120, 300),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 320, 320),
      });

      final torsoAngle = PosePostureHelper.torsoAngleFromHorizontal(plank);
      expect(torsoAngle, lessThan(15));
      expect(PosePostureHelper.isPushUpPosition(plank), isTrue);
      expect(PosePostureHelper.isSquatPosition(plank), isFalse);
    });

    test('accepts deep squat forward lean (~40 degrees from horizontal)', () {
      final deepSquat = _pose({
        PoseJoint.rightShoulder: _pt(PoseJoint.rightShoulder, 200, 200),
        PoseJoint.rightHip: _pt(PoseJoint.rightHip, 300, 285),
      });

      final torsoAngle = PosePostureHelper.torsoAngleFromHorizontal(deepSquat);
      expect(torsoAngle, closeTo(40.4, 1.0));
      expect(PosePostureHelper.isSquatPosition(deepSquat), isTrue);
      expect(PosePostureHelper.isPushUpPosition(deepSquat), isTrue);
    });

    test('returns false for both when shoulder/hip confidence is too low', () {
      final lowConf = _pose({
        PoseJoint.leftShoulder: _pt(
          PoseJoint.leftShoulder,
          120,
          300,
          likelihood: 0.4,
        ),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 320, 300, likelihood: 0.4),
      });

      expect(PosePostureHelper.torsoAngleFromHorizontal(lowConf), isNull);
      expect(PosePostureHelper.isPushUpPosition(lowConf), isFalse);
      expect(PosePostureHelper.isSquatPosition(lowConf), isFalse);
    });
  });

  group('PosePostureHelper noise-resistant angle extraction', () {
    test('prefers higher-confidence side when gap exceeds threshold', () {
      // Left knee = 90° (high confidence 0.95)
      // Right knee = 180° (noisy occluded side 0.68, gap = 0.27 > 0.15)
      final pose = _pose({
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 0, 0, likelihood: 0.95),
        PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 0, 100, likelihood: 0.95),
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          100,
          100,
          likelihood: 0.95,
        ),
        PoseJoint.rightHip: _pt(PoseJoint.rightHip, 0, 0, likelihood: 0.68),
        PoseJoint.rightKnee: _pt(PoseJoint.rightKnee, 0, 100, likelihood: 0.68),
        PoseJoint.rightAnkle: _pt(
          PoseJoint.rightAnkle,
          0,
          200,
          likelihood: 0.68,
        ),
      });

      expect(PosePostureHelper.extractKneeAngle(pose), closeTo(90.0, 1e-6));
    });

    test('averages both sides when confidence is comparable', () {
      final pose = _pose({
        PoseJoint.leftShoulder: _pt(
          PoseJoint.leftShoulder,
          0,
          0,
          likelihood: 0.9,
        ),
        PoseJoint.leftElbow: _pt(PoseJoint.leftElbow, 0, 100, likelihood: 0.9),
        PoseJoint.leftWrist: _pt(
          PoseJoint.leftWrist,
          100,
          100,
          likelihood: 0.9,
        ),
        PoseJoint.rightShoulder: _pt(
          PoseJoint.rightShoulder,
          0,
          0,
          likelihood: 0.85,
        ),
        PoseJoint.rightElbow: _pt(
          PoseJoint.rightElbow,
          0,
          100,
          likelihood: 0.85,
        ),
        PoseJoint.rightWrist: _pt(
          PoseJoint.rightWrist,
          0,
          200,
          likelihood: 0.85,
        ),
      });

      expect(PosePostureHelper.extractElbowAngle(pose), closeTo(135.0, 1e-6));
    });

    test('recognizes angled 3/4 push-up and plank (~52 degrees) while blocking standing', () {
      final angled = _pose({
        PoseJoint.leftShoulder: _pt(PoseJoint.leftShoulder, 100, 150),
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 178, 250),
      });

      final torsoAngle = PosePostureHelper.torsoAngleFromHorizontal(angled);
      expect(torsoAngle, closeTo(52.0, 1.0));
      expect(PosePostureHelper.isPushUpPosition(angled), isTrue);
      expect(PosePostureHelper.isPlankPosition(angled), isTrue);
    });

    test('filters out limbs below liveMinConfidence (0.55)', () {
      final pose = _pose({
        PoseJoint.leftHip: _pt(PoseJoint.leftHip, 0, 0, likelihood: 0.48),
        PoseJoint.leftKnee: _pt(PoseJoint.leftKnee, 0, 100, likelihood: 0.48),
        PoseJoint.leftAnkle: _pt(
          PoseJoint.leftAnkle,
          100,
          100,
          likelihood: 0.48,
        ),
      });

      expect(PosePostureHelper.extractKneeAngle(pose), isNull);
    });
  });
}
