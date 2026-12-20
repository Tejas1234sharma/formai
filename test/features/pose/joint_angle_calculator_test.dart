import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/body_side.dart';
import 'package:form_ai/features/pose/domain/entities/pose_detection_result.dart';
import 'package:form_ai/features/pose/domain/entities/pose_joint.dart';
import 'package:form_ai/features/pose/domain/entities/pose_landmark_point.dart';
import 'package:form_ai/features/pose/domain/usecases/joint_angle_calculator.dart';

PoseLandmarkPoint _pt(
  double x,
  double y, {
  PoseJoint joint = PoseJoint.leftKnee,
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

PoseDetectionResult _result(Map<PoseJoint, PoseLandmarkPoint> landmarks) {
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
  group('JointAngleCalculator.calculateAngle', () {
    test('returns 180 degrees for collinear opposite rays (straight leg)', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(0, 0),
        _pt(0, 100),
        _pt(0, 200),
      );
      expect(angle, closeTo(180.0, 1e-6));
    });

    test('returns 90 degrees for perpendicular rays (right angle)', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(0, 100),
        _pt(0, 0),
        _pt(100, 0),
      );
      expect(angle, closeTo(90.0, 1e-6));
    });

    test('returns 45 degrees for an acute diagonal bend', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(100, 0),
        _pt(0, 0),
        _pt(100, 100),
      );
      expect(angle, closeTo(45.0, 1e-6));
    });

    test('returns 0 degrees for overlapping same-direction rays', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(50, 0),
        _pt(0, 0),
        _pt(100, 0),
      );
      expect(angle, closeTo(0.0, 1e-6));
    });

    test('returns 135 degrees for an obtuse diagonal bend', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(-100, 0),
        _pt(0, 0),
        _pt(100, 100),
      );
      expect(angle, closeTo(135.0, 1e-6));
    });

    test('is symmetric with respect to outer landmark order', () {
      final a = _pt(30, 80);
      final b = _pt(10, 20);
      final c = _pt(90, 10);

      final abc = JointAngleCalculator.calculateAngle(a, b, c);
      final cba = JointAngleCalculator.calculateAngle(c, b, a);
      expect(abc, closeTo(cba!, 1e-9));
    });

    test('is invariant to translation, uniform scaling, and negative coords', () {
      final base = JointAngleCalculator.calculateAngle(
        _pt(1, 0),
        _pt(0, 0),
        _pt(1, 1),
      );
      final transformed = JointAngleCalculator.calculateAngle(
        _pt(-200 + 1 * 37.5, -50 + 0 * 37.5),
        _pt(-200, -50),
        _pt(-200 + 1 * 37.5, -50 + 1 * 37.5),
      );
      expect(transformed, closeTo(base!, 1e-9));
    });

    test('handles large collinear vectors without NaN from rounding', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(0, 0),
        _pt(10000 * math.sqrt2, 10000 * math.sqrt2),
        _pt(20000 * math.sqrt2, 20000 * math.sqrt2),
      );
      expect(angle, isNotNull);
      expect(angle!.isNaN, isFalse);
      expect(angle, closeTo(180.0, 1e-5));
    });

    test('returns null when any landmark is below minConfidence', () {
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(0, 100, likelihood: 0.49),
          _pt(0, 0),
          _pt(100, 0),
        ),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(0, 100),
          _pt(0, 0, likelihood: 0.49),
          _pt(100, 0),
        ),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(0, 100),
          _pt(0, 0),
          _pt(100, 0, likelihood: 0.49),
        ),
        isNull,
      );
    });

    test('accepts landmark confidence exactly equal to minConfidence', () {
      final angle = JointAngleCalculator.calculateAngle(
        _pt(0, 100, likelihood: 0.7),
        _pt(0, 0, likelihood: 0.7),
        _pt(100, 0, likelihood: 0.7),
        minConfidence: 0.7,
      );
      expect(angle, closeTo(90.0, 1e-6));
    });

    test('returns null for coincident points (zero-length vector)', () {
      expect(
        JointAngleCalculator.calculateAngle(_pt(5, 5), _pt(5, 5), _pt(10, 5)),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(_pt(10, 5), _pt(5, 5), _pt(5, 5)),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(_pt(5, 5), _pt(5, 5), _pt(5, 5)),
        isNull,
      );
    });

    test('returns null for non-finite coordinates', () {
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(double.nan, 0),
          _pt(0, 0),
          _pt(10, 0),
        ),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(0, double.infinity),
          _pt(0, 0),
          _pt(10, 0),
        ),
        isNull,
      );
      expect(
        JointAngleCalculator.calculateAngle(
          _pt(0, 10),
          _pt(double.negativeInfinity, 0),
          _pt(10, 0),
        ),
        isNull,
      );
    });
  });

  group('JointAngleCalculator body helpers', () {
    test('computes kneeAngle for left and right sides', () {
      final pose = _result({
        PoseJoint.leftHip: _pt(0, 0, joint: PoseJoint.leftHip),
        PoseJoint.leftKnee: _pt(0, 100, joint: PoseJoint.leftKnee),
        PoseJoint.leftAnkle: _pt(100, 100, joint: PoseJoint.leftAnkle),
        PoseJoint.rightHip: _pt(0, 0, joint: PoseJoint.rightHip),
        PoseJoint.rightKnee: _pt(0, 100, joint: PoseJoint.rightKnee),
        PoseJoint.rightAnkle: _pt(0, 200, joint: PoseJoint.rightAnkle),
      });

      expect(
        JointAngleCalculator.kneeAngle(pose, side: BodySide.left),
        closeTo(90.0, 1e-6),
      );
      expect(
        JointAngleCalculator.kneeAngle(pose, side: BodySide.right),
        closeTo(180.0, 1e-6),
      );
    });

    test('computes hipAngle for left and right sides', () {
      final pose = _result({
        PoseJoint.leftShoulder: _pt(0, 0, joint: PoseJoint.leftShoulder),
        PoseJoint.leftHip: _pt(0, 100, joint: PoseJoint.leftHip),
        PoseJoint.leftKnee: _pt(100, 0, joint: PoseJoint.leftKnee),
        PoseJoint.rightShoulder: _pt(0, 0, joint: PoseJoint.rightShoulder),
        PoseJoint.rightHip: _pt(0, 100, joint: PoseJoint.rightHip),
        PoseJoint.rightKnee: _pt(0, 200, joint: PoseJoint.rightKnee),
      });

      expect(
        JointAngleCalculator.hipAngle(pose, side: BodySide.left),
        closeTo(45.0, 1e-6),
      );
      expect(
        JointAngleCalculator.hipAngle(pose, side: BodySide.right),
        closeTo(180.0, 1e-6),
      );
    });

    test('computes elbowAngle for left and right sides', () {
      final pose = _result({
        PoseJoint.leftShoulder: _pt(0, 0, joint: PoseJoint.leftShoulder),
        PoseJoint.leftElbow: _pt(0, 100, joint: PoseJoint.leftElbow),
        PoseJoint.leftWrist: _pt(100, 100, joint: PoseJoint.leftWrist),
        PoseJoint.rightShoulder: _pt(0, 0, joint: PoseJoint.rightShoulder),
        PoseJoint.rightElbow: _pt(0, 100, joint: PoseJoint.rightElbow),
        PoseJoint.rightWrist: _pt(100, 0, joint: PoseJoint.rightWrist),
      });

      expect(
        JointAngleCalculator.elbowAngle(pose, side: BodySide.left),
        closeTo(90.0, 1e-6),
      );
      expect(
        JointAngleCalculator.elbowAngle(pose, side: BodySide.right),
        closeTo(45.0, 1e-6),
      );
    });

    test('computes shoulderAngle for left and right sides', () {
      final pose = _result({
        PoseJoint.leftHip: _pt(0, 200, joint: PoseJoint.leftHip),
        PoseJoint.leftShoulder: _pt(0, 100, joint: PoseJoint.leftShoulder),
        PoseJoint.leftElbow: _pt(100, 100, joint: PoseJoint.leftElbow),
        PoseJoint.rightHip: _pt(0, 200, joint: PoseJoint.rightHip),
        PoseJoint.rightShoulder: _pt(0, 100, joint: PoseJoint.rightShoulder),
        PoseJoint.rightElbow: _pt(0, 0, joint: PoseJoint.rightElbow),
      });

      expect(
        JointAngleCalculator.shoulderAngle(pose, side: BodySide.left),
        closeTo(90.0, 1e-6),
      );
      expect(
        JointAngleCalculator.shoulderAngle(pose, side: BodySide.right),
        closeTo(180.0, 1e-6),
      );
    });

    test('returns null when any required landmark is missing', () {
      final emptyPose = _result(const {});
      expect(
        JointAngleCalculator.kneeAngle(emptyPose, side: BodySide.left),
        isNull,
      );
      expect(
        JointAngleCalculator.hipAngle(emptyPose, side: BodySide.right),
        isNull,
      );
      expect(
        JointAngleCalculator.elbowAngle(emptyPose, side: BodySide.left),
        isNull,
      );
      expect(
        JointAngleCalculator.shoulderAngle(emptyPose, side: BodySide.right),
        isNull,
      );

      final partialKnee = _result({
        PoseJoint.leftHip: _pt(0, 0, joint: PoseJoint.leftHip),
        PoseJoint.leftKnee: _pt(0, 100, joint: PoseJoint.leftKnee),
      });
      expect(
        JointAngleCalculator.kneeAngle(partialKnee, side: BodySide.left),
        isNull,
      );
    });

    test('forwards minConfidence threshold through helpers', () {
      final pose = _result({
        PoseJoint.leftHip: _pt(0, 0, joint: PoseJoint.leftHip, likelihood: 0.6),
        PoseJoint.leftKnee: _pt(
          0,
          100,
          joint: PoseJoint.leftKnee,
          likelihood: 0.6,
        ),
        PoseJoint.leftAnkle: _pt(
          100,
          100,
          joint: PoseJoint.leftAnkle,
          likelihood: 0.6,
        ),
      });

      expect(
        JointAngleCalculator.kneeAngle(
          pose,
          side: BodySide.left,
          minConfidence: 0.5,
        ),
        closeTo(90.0, 1e-6),
      );
      expect(
        JointAngleCalculator.kneeAngle(
          pose,
          side: BodySide.left,
          minConfidence: 0.8,
        ),
        isNull,
      );
    });
  });
}
