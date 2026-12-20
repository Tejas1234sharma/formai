import 'dart:math' as math;

import '../entities/body_side.dart';
import '../entities/pose_detection_result.dart';
import '../entities/pose_joint.dart';
import '../entities/pose_landmark_point.dart';

/// Pure-Dart joint angle calculations using 2D `(x, y)` landmark coordinates.
///
/// Uses 2D vectors because single-camera ML Kit `z` depth values are noisy
/// relative to `(x, y)` image coordinates.
abstract final class JointAngleCalculator {
  /// Default minimum landmark confidence required to compute an angle.
  static const double defaultMinConfidence = 0.5;

  /// Computes the interior angle at vertex [b] formed by segments `b -> a` and
  /// `b -> c`, returning degrees in `[0.0, 180.0]`.
  ///
  /// Returns `null` when any landmark is below [minConfidence], contains
  /// non-finite coordinates, or forms a zero-length vector.
  static double? calculateAngle(
    PoseLandmarkPoint a,
    PoseLandmarkPoint b,
    PoseLandmarkPoint c, {
    double minConfidence = defaultMinConfidence,
  }) {
    if (a.likelihood < minConfidence ||
        b.likelihood < minConfidence ||
        c.likelihood < minConfidence) {
      return null;
    }

    if (!_isFinite(a) || !_isFinite(b) || !_isFinite(c)) {
      return null;
    }

    final baX = a.x - b.x;
    final baY = a.y - b.y;
    final bcX = c.x - b.x;
    final bcY = c.y - b.y;

    final baMag = math.sqrt(baX * baX + baY * baY);
    final bcMag = math.sqrt(bcX * bcX + bcY * bcY);
    if (baMag == 0 || bcMag == 0) {
      return null;
    }

    final dot = baX * bcX + baY * bcY;
    // Clamp to [-1, 1] so floating-point rounding cannot cause acos(NaN).
    final cosTheta = (dot / (baMag * bcMag)).clamp(-1.0, 1.0);
    return math.acos(cosTheta) * (180.0 / math.pi);
  }

  /// Looks up [first], [vertex], and [last] in [result] and computes the angle
  /// at [vertex]. Returns `null` if any landmark is missing or invalid.
  static double? angleForJoints(
    PoseDetectionResult result,
    PoseJoint first,
    PoseJoint vertex,
    PoseJoint last, {
    double minConfidence = defaultMinConfidence,
  }) {
    final a = result.landmarks[first];
    final b = result.landmarks[vertex];
    final c = result.landmarks[last];
    if (a == null || b == null || c == null) {
      return null;
    }

    return calculateAngle(a, b, c, minConfidence: minConfidence);
  }

  /// Computes the knee angle (`hip -> knee -> ankle`) for [side].
  static double? kneeAngle(
    PoseDetectionResult result, {
    required BodySide side,
    double minConfidence = defaultMinConfidence,
  }) {
    return switch (side) {
      BodySide.left => angleForJoints(
        result,
        PoseJoint.leftHip,
        PoseJoint.leftKnee,
        PoseJoint.leftAnkle,
        minConfidence: minConfidence,
      ),
      BodySide.right => angleForJoints(
        result,
        PoseJoint.rightHip,
        PoseJoint.rightKnee,
        PoseJoint.rightAnkle,
        minConfidence: minConfidence,
      ),
    };
  }

  /// Computes the hip angle (`shoulder -> hip -> knee`) for [side].
  static double? hipAngle(
    PoseDetectionResult result, {
    required BodySide side,
    double minConfidence = defaultMinConfidence,
  }) {
    return switch (side) {
      BodySide.left => angleForJoints(
        result,
        PoseJoint.leftShoulder,
        PoseJoint.leftHip,
        PoseJoint.leftKnee,
        minConfidence: minConfidence,
      ),
      BodySide.right => angleForJoints(
        result,
        PoseJoint.rightShoulder,
        PoseJoint.rightHip,
        PoseJoint.rightKnee,
        minConfidence: minConfidence,
      ),
    };
  }

  /// Computes the elbow angle (`shoulder -> elbow -> wrist`) for [side].
  static double? elbowAngle(
    PoseDetectionResult result, {
    required BodySide side,
    double minConfidence = defaultMinConfidence,
  }) {
    return switch (side) {
      BodySide.left => angleForJoints(
        result,
        PoseJoint.leftShoulder,
        PoseJoint.leftElbow,
        PoseJoint.leftWrist,
        minConfidence: minConfidence,
      ),
      BodySide.right => angleForJoints(
        result,
        PoseJoint.rightShoulder,
        PoseJoint.rightElbow,
        PoseJoint.rightWrist,
        minConfidence: minConfidence,
      ),
    };
  }

  /// Computes the shoulder angle (`hip -> shoulder -> elbow`) for [side].
  static double? shoulderAngle(
    PoseDetectionResult result, {
    required BodySide side,
    double minConfidence = defaultMinConfidence,
  }) {
    return switch (side) {
      BodySide.left => angleForJoints(
        result,
        PoseJoint.leftHip,
        PoseJoint.leftShoulder,
        PoseJoint.leftElbow,
        minConfidence: minConfidence,
      ),
      BodySide.right => angleForJoints(
        result,
        PoseJoint.rightHip,
        PoseJoint.rightShoulder,
        PoseJoint.rightElbow,
        minConfidence: minConfidence,
      ),
    };
  }

  static bool _isFinite(PoseLandmarkPoint point) {
    return point.x.isFinite && point.y.isFinite;
  }
}
