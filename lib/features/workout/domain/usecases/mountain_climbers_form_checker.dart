import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/mountain_climbers_form_check.dart';
import 'angle_smoother.dart';
import 'pose_posture_helper.dart';

/// Pure-Dart mountain climbers starting-position form checker for portrait
/// side view (horizontal body inside the portrait frame).
///
/// Validates three checks before counting begins:
/// 1. Full body in frame side view (shoulder, wrist, hip, ankle visible;
///    torso roughly horizontal)
/// 2. Shoulders above wrists (`|wrist.x - shoulder.x| / torsoLength <= 0.35`
///    and wrist below shoulder)
/// 3. Body roughly straight line (shoulder–hip–ankle angle `>= 155°`)
class MountainClimbersFormChecker {
  MountainClimbersFormChecker({
    this.minConfidence = PosePostureHelper.liveMinConfidence,
    this.maxTorsoAngleFromHorizontal = PosePostureHelper.maxPushUpTorsoAngle,
    this.maxWristOffsetRatio = 0.35,
    this.minStraightBackDegrees = 155.0,
    double smoothingAlpha = 0.35,
  }) : _backSmoother = AngleSmoother(alpha: smoothingAlpha),
       _wristOffsetSmoother = AngleSmoother(alpha: smoothingAlpha);

  final double minConfidence;
  final double maxTorsoAngleFromHorizontal;
  final double maxWristOffsetRatio;
  final double minStraightBackDegrees;

  final AngleSmoother _backSmoother;
  final AngleSmoother _wristOffsetSmoother;

  /// Evaluates [pose] and returns one pass/fail status + cue per check.
  MountainClimbersFormCheckResult check(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      return _allMissing(cue: 'Step into frame');
    }

    final side = _selectBestSide(pose);
    if (side == null) {
      return _allMissing(cue: 'Step into frame');
    }

    final shoulder = pose.landmarks[_shoulderJoint(side)]!;
    final wrist = pose.landmarks[_wristJoint(side)]!;
    final hip = pose.landmarks[_hipJoint(side)]!;
    final ankle = pose.landmarks[_ankleJoint(side)]!;

    final dxTorso = (hip.x - shoulder.x).abs();
    final dyTorso = (hip.y - shoulder.y).abs();
    final torsoLength = math.sqrt(dxTorso * dxTorso + dyTorso * dyTorso);
    final torsoAngle = torsoLength > 1e-6
        ? math.atan2(dyTorso, dxTorso) * (180.0 / math.pi)
        : null;
    final isHorizontal =
        torsoAngle != null && torsoAngle <= maxTorsoAngleFromHorizontal;

    // Check 1: Full body horizontal in frame (side view).
    final bodyInFrame = isHorizontal
        ? const MountainClimbersCheckStatus(
            label: 'Full body (side view)',
            passed: true,
          )
        : const MountainClimbersCheckStatus(
            label: 'Full body (side view)',
            passed: false,
            cue: 'Get into plank position',
          );

    // Check 2: Shoulders above wrists.
    final rawOffset = torsoLength > 1e-6
        ? (wrist.x - shoulder.x).abs() / torsoLength
        : null;
    final wristOffset = _wristOffsetSmoother.add(rawOffset);
    final wristBelowShoulder = wrist.y > shoulder.y;

    final shouldersAboveWrists =
        wristOffset != null &&
            wristBelowShoulder &&
            wristOffset <= maxWristOffsetRatio
        ? const MountainClimbersCheckStatus(
            label: 'Shoulders above wrists',
            passed: true,
          )
        : const MountainClimbersCheckStatus(
            label: 'Shoulders above wrists',
            passed: false,
            cue: 'Stack shoulders over wrists',
          );

    // Check 3: Body roughly straight line (shoulder–hip–ankle >= 155°).
    final rawBack = JointAngleCalculator.calculateAngle(
      shoulder,
      hip,
      ankle,
      minConfidence: minConfidence,
    );
    final backAngle = _backSmoother.add(rawBack);

    final MountainClimbersCheckStatus bodyStraight;
    if (backAngle == null) {
      bodyStraight = const MountainClimbersCheckStatus(
        label: 'Body straight',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (backAngle >= minStraightBackDegrees) {
      bodyStraight = const MountainClimbersCheckStatus(
        label: 'Body straight',
        passed: true,
      );
    } else {
      // +y is downward: hip.y > lineY -> sagging -> "Lift your hips".
      final dx = ankle.x - shoulder.x;
      var signedDeviation = 0.0;
      if (dx.abs() > 1e-6) {
        final t = (hip.x - shoulder.x) / dx;
        final lineY = shoulder.y + t * (ankle.y - shoulder.y);
        signedDeviation = hip.y - lineY;
      }
      bodyStraight = MountainClimbersCheckStatus(
        label: 'Body straight',
        passed: false,
        cue: signedDeviation >= 0 ? 'Lift your hips' : 'Lower your hips',
      );
    }

    return MountainClimbersFormCheckResult(
      bodyInFrame: bodyInFrame,
      shouldersAboveWrists: shouldersAboveWrists,
      bodyStraight: bodyStraight,
      backAngle: backAngle,
      wristOffsetRatio: wristOffset,
    );
  }

  /// Clears smoothing history.
  void reset() {
    _backSmoother.reset();
    _wristOffsetSmoother.reset();
  }

  BodySide? _selectBestSide(PoseDetectionResult pose) {
    final left = _sideScore(pose, BodySide.left);
    final right = _sideScore(pose, BodySide.right);
    if (left == null && right == null) return null;
    if (right == null) return BodySide.left;
    if (left == null) return BodySide.right;
    return left >= right ? BodySide.left : BodySide.right;
  }

  double? _sideScore(PoseDetectionResult pose, BodySide side) {
    final s = pose.landmarks[_shoulderJoint(side)];
    final w = pose.landmarks[_wristJoint(side)];
    final h = pose.landmarks[_hipJoint(side)];
    final a = pose.landmarks[_ankleJoint(side)];
    if (s == null || w == null || h == null || a == null) return null;
    if (s.likelihood < minConfidence ||
        w.likelihood < minConfidence ||
        h.likelihood < minConfidence ||
        a.likelihood < minConfidence) {
      return null;
    }
    return (s.likelihood + w.likelihood + h.likelihood + a.likelihood) / 4.0;
  }

  MountainClimbersFormCheckResult _allMissing({required String cue}) {
    return MountainClimbersFormCheckResult(
      bodyInFrame: MountainClimbersCheckStatus(
        label: 'Full body (side view)',
        passed: false,
        cue: cue,
      ),
      shouldersAboveWrists: MountainClimbersCheckStatus(
        label: 'Shoulders above wrists',
        passed: false,
        cue: cue,
      ),
      bodyStraight: MountainClimbersCheckStatus(
        label: 'Body straight',
        passed: false,
        cue: cue,
      ),
    );
  }

  PoseJoint _shoulderJoint(BodySide side) => side == BodySide.left
      ? PoseJoint.leftShoulder
      : PoseJoint.rightShoulder;

  PoseJoint _wristJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftWrist : PoseJoint.rightWrist;

  PoseJoint _hipJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftHip : PoseJoint.rightHip;

  PoseJoint _ankleJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftAnkle : PoseJoint.rightAnkle;
}
