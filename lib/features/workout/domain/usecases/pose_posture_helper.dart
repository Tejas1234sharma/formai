import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/plank_state.dart';

/// Pure-Dart posture validation and noise-resistant joint angle extraction.
///
/// Helps prevent false rep counts caused by:
/// - Wrong body orientation (e.g. waving arms while standing in push-up mode)
/// - Low-confidence or occluded far-side limbs corrupting left/right averages
abstract final class PosePostureHelper {
  /// Stricter confidence threshold for live rep counting (vs raw overlay).
  static const double liveMinConfidence = 0.55;

  /// If one side's average confidence exceeds the other by more than this,
  /// only the cleaner side is used.
  static const double sideConfidenceGap = 0.15;

  /// Maximum torso angle from horizontal for a valid push-up/plank posture.
  /// (`0°` = flat horizontal, `90°` = standing upright.)
  /// Set to `60°` so angled 3/4 or slightly elevated cameras still detect
  /// floor exercises while blocking upright standing (`75°–90°`).
  static const double maxPushUpTorsoAngle = 60.0;

  /// Minimum torso angle from horizontal for a valid squat posture.
  static const double minSquatTorsoAngle = 25.0;

  /// Computes the torso angle relative to horizontal in `[0°, 90°]`, where
  /// `0°` is flat horizontal (push-up/plank) and `90°` is upright (standing).
  ///
  /// Uses absolute deltas so the result is invariant to camera mirroring and
  /// left- vs right-facing orientation.
  static double? torsoAngleFromHorizontal(
    PoseDetectionResult pose, {
    double minConfidence = 0.5,
  }) {
    final left = _sideTorsoAngle(
      pose,
      shoulderJoint: PoseJoint.leftShoulder,
      hipJoint: PoseJoint.leftHip,
      minConfidence: minConfidence,
    );
    final right = _sideTorsoAngle(
      pose,
      shoulderJoint: PoseJoint.rightShoulder,
      hipJoint: PoseJoint.rightHip,
      minConfidence: minConfidence,
    );

    return _combineSides(left, right);
  }

  /// True when the user's torso is approximately horizontal (push-up posture).
  static bool isPushUpPosition(
    PoseDetectionResult pose, {
    double minConfidence = 0.5,
  }) {
    final torsoAngle = torsoAngleFromHorizontal(
      pose,
      minConfidence: minConfidence,
    );
    return torsoAngle != null && torsoAngle <= maxPushUpTorsoAngle;
  }

  /// True when the user's torso is upright or moderately hinged (squat posture).
  static bool isSquatPosition(
    PoseDetectionResult pose, {
    double minConfidence = 0.5,
  }) {
    final torsoAngle = torsoAngleFromHorizontal(
      pose,
      minConfidence: minConfidence,
    );
    return torsoAngle != null && torsoAngle >= minSquatTorsoAngle;
  }

  /// Extracts a noise-resistant knee angle from [pose].
  ///
  /// Uses the cleaner leg when one side is substantially more confident,
  /// averages both when confidence is comparable, and returns `null` when
  /// neither leg meets [minConfidence].
  static double? extractKneeAngle(
    PoseDetectionResult pose, {
    double minConfidence = liveMinConfidence,
  }) {
    final left = _sideAngleWithConfidence(
      pose,
      first: PoseJoint.leftHip,
      vertex: PoseJoint.leftKnee,
      last: PoseJoint.leftAnkle,
      angle: JointAngleCalculator.kneeAngle(
        pose,
        side: BodySide.left,
        minConfidence: minConfidence,
      ),
    );
    final right = _sideAngleWithConfidence(
      pose,
      first: PoseJoint.rightHip,
      vertex: PoseJoint.rightKnee,
      last: PoseJoint.rightAnkle,
      angle: JointAngleCalculator.kneeAngle(
        pose,
        side: BodySide.right,
        minConfidence: minConfidence,
      ),
    );

    return _combineSides(left, right);
  }

  /// Extracts a noise-resistant elbow angle from [pose].
  ///
  /// Uses the cleaner arm when one side is substantially more confident,
  /// averages both when confidence is comparable, and returns `null` when
  /// neither arm meets [minConfidence].
  static double? extractElbowAngle(
    PoseDetectionResult pose, {
    double minConfidence = liveMinConfidence,
  }) {
    final left = _sideAngleWithConfidence(
      pose,
      first: PoseJoint.leftShoulder,
      vertex: PoseJoint.leftElbow,
      last: PoseJoint.leftWrist,
      angle: JointAngleCalculator.elbowAngle(
        pose,
        side: BodySide.left,
        minConfidence: minConfidence,
      ),
    );
    final right = _sideAngleWithConfidence(
      pose,
      first: PoseJoint.rightShoulder,
      vertex: PoseJoint.rightElbow,
      last: PoseJoint.rightWrist,
      angle: JointAngleCalculator.elbowAngle(
        pose,
        side: BodySide.right,
        minConfidence: minConfidence,
      ),
    );

    return _combineSides(left, right);
  }

  /// True when the user's torso is approximately horizontal (plank posture).
  static bool isPlankPosition(
    PoseDetectionResult pose, {
    double minConfidence = 0.5,
  }) {
    return isPushUpPosition(pose, minConfidence: minConfidence);
  }

  /// Extracts shoulder–hip–ankle alignment for plank form tracking.
  ///
  /// Uses the cleaner side when one side is substantially more confident,
  /// averages both angles when confidence is comparable, and returns `null`
  /// when neither side meets [minConfidence].
  static PlankAlignment? extractPlankAlignment(
    PoseDetectionResult pose, {
    double minConfidence = liveMinConfidence,
  }) {
    final left = _sidePlankAlignment(
      pose,
      shoulderJoint: PoseJoint.leftShoulder,
      hipJoint: PoseJoint.leftHip,
      ankleJoint: PoseJoint.leftAnkle,
      minConfidence: minConfidence,
    );
    final right = _sidePlankAlignment(
      pose,
      shoulderJoint: PoseJoint.rightShoulder,
      hipJoint: PoseJoint.rightHip,
      ankleJoint: PoseJoint.rightAnkle,
      minConfidence: minConfidence,
    );

    if (left == null && right == null) return null;
    if (left == null) return right!.alignment;
    if (right == null) return left.alignment;

    final gap = left.confidence - right.confidence;
    if (gap.abs() > sideConfidenceGap) {
      return gap > 0 ? left.alignment : right.alignment;
    }

    final avgAngle = (left.alignment.angleDegrees + right.alignment.angleDegrees) / 2.0;
    final avgDeviation = (180.0 - avgAngle).clamp(0.0, 180.0);
    final primaryDirection = gap >= 0
        ? left.alignment.direction
        : right.alignment.direction;
    return PlankAlignment(
      angleDegrees: avgAngle,
      deviationDegrees: avgDeviation,
      direction: primaryDirection,
    );
  }

  static _ScoredPlankAlignment? _sidePlankAlignment(
    PoseDetectionResult pose, {
    required PoseJoint shoulderJoint,
    required PoseJoint hipJoint,
    required PoseJoint ankleJoint,
    required double minConfidence,
  }) {
    final angle = JointAngleCalculator.angleForJoints(
      pose,
      shoulderJoint,
      hipJoint,
      ankleJoint,
      minConfidence: minConfidence,
    );
    if (angle == null) return null;

    final shoulder = pose.landmarks[shoulderJoint]!;
    final hip = pose.landmarks[hipJoint]!;
    final ankle = pose.landmarks[ankleJoint]!;
    final deviation = (180.0 - angle).clamp(0.0, 180.0);

    // Compare hip vertical position against the shoulder–ankle line.
    // In upright image coordinates, +y points downward:
    //   hip.y > lineY -> hip sagging below line (hipsTooLow)
    //   hip.y < lineY -> hip piked above line (hipsTooHigh)
    var direction = PlankHipDirection.aligned;
    final dx = ankle.x - shoulder.x;
    if (dx.abs() > 1e-6) {
      final t = (hip.x - shoulder.x) / dx;
      final lineY = shoulder.y + t * (ankle.y - shoulder.y);
      if (hip.y > lineY) {
        direction = PlankHipDirection.hipsTooLow;
      } else if (hip.y < lineY) {
        direction = PlankHipDirection.hipsTooHigh;
      }
    }

    final confidence =
        (shoulder.likelihood + hip.likelihood + ankle.likelihood) / 3.0;
    return _ScoredPlankAlignment(
      alignment: PlankAlignment(
        angleDegrees: angle,
        deviationDegrees: deviation,
        direction: direction,
      ),
      confidence: confidence,
    );
  }

  static _ScoredAngle? _sideTorsoAngle(
    PoseDetectionResult pose, {
    required PoseJoint shoulderJoint,
    required PoseJoint hipJoint,
    required double minConfidence,
  }) {
    final shoulder = pose.landmarks[shoulderJoint];
    final hip = pose.landmarks[hipJoint];
    if (shoulder == null || hip == null) return null;
    if (shoulder.likelihood < minConfidence || hip.likelihood < minConfidence) {
      return null;
    }

    final dx = (hip.x - shoulder.x).abs();
    final dy = (hip.y - shoulder.y).abs();
    if (dx == 0 && dy == 0) return null;
    if (!dx.isFinite || !dy.isFinite) return null;

    final degrees = math.atan2(dy, dx) * (180.0 / math.pi);
    final confidence = (shoulder.likelihood + hip.likelihood) / 2.0;
    return _ScoredAngle(angle: degrees, confidence: confidence);
  }

  static _ScoredAngle? _sideAngleWithConfidence(
    PoseDetectionResult pose, {
    required PoseJoint first,
    required PoseJoint vertex,
    required PoseJoint last,
    required double? angle,
  }) {
    if (angle == null) return null;
    final a = pose.landmarks[first];
    final b = pose.landmarks[vertex];
    final c = pose.landmarks[last];
    if (a == null || b == null || c == null) return null;

    final confidence = (a.likelihood + b.likelihood + c.likelihood) / 3.0;
    return _ScoredAngle(angle: angle, confidence: confidence);
  }

  static double? _combineSides(_ScoredAngle? left, _ScoredAngle? right) {
    if (left == null && right == null) return null;
    if (left == null) return right!.angle;
    if (right == null) return left.angle;

    final gap = left.confidence - right.confidence;
    if (gap.abs() > sideConfidenceGap) {
      return gap > 0 ? left.angle : right.angle;
    }
    return (left.angle + right.angle) / 2.0;
  }
}

class _ScoredAngle {
  const _ScoredAngle({required this.angle, required this.confidence});

  final double angle;
  final double confidence;
}

class _ScoredPlankAlignment {
  const _ScoredPlankAlignment({
    required this.alignment,
    required this.confidence,
  });

  final PlankAlignment alignment;
  final double confidence;
}
