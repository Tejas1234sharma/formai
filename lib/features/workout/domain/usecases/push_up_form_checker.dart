import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/push_up_form_check.dart';
import 'angle_smoother.dart';
import 'pose_posture_helper.dart';

/// Pure-Dart push-up starting-position form checker.
///
/// Validates four checks with smoothed metrics so the checklist does not
/// flicker:
/// 1. Arms straight (elbow angle > 160°)
/// 2. Hands under shoulders (normalized horizontal wrist offset within ±0.25)
/// 3. Back straight (shoulder–hip–ankle angle > 160°, sag vs pike via signed Y)
/// 4. Body horizontal and in frame (S/E/W/H confidence >= 0.55, torso <= 60°)
class PushUpFormChecker {
  PushUpFormChecker({
    this.minConfidence = PosePostureHelper.liveMinConfidence,
    this.minStraightElbowDegrees = 160.0,
    this.minStraightBackDegrees = 160.0,
    this.maxWristOffsetRatio = 0.25,
    this.maxTorsoAngleFromHorizontal = PosePostureHelper.maxPushUpTorsoAngle,
    double smoothingAlpha = 0.35,
  }) : _elbowSmoother = AngleSmoother(alpha: smoothingAlpha),
       _backSmoother = AngleSmoother(alpha: smoothingAlpha),
       _wristOffsetSmoother = AngleSmoother(alpha: smoothingAlpha);

  final double minConfidence;
  final double minStraightElbowDegrees;
  final double minStraightBackDegrees;
  final double maxWristOffsetRatio;
  final double maxTorsoAngleFromHorizontal;

  final AngleSmoother _elbowSmoother;
  final AngleSmoother _backSmoother;
  final AngleSmoother _wristOffsetSmoother;

  /// Evaluates [pose] and returns one pass/fail status + cue per check.
  PushUpFormCheckResult check(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      return _allMissing(cue: 'Step into frame');
    }

    final side = _selectBestSide(pose);
    if (side == null) {
      return _allMissing(cue: 'Step into frame');
    }

    final shoulder = pose.landmarks[_shoulderJoint(side)]!;
    final elbow = pose.landmarks[_elbowJoint(side)]!;
    final wrist = pose.landmarks[_wristJoint(side)]!;
    final hip = pose.landmarks[_hipJoint(side)]!;
    final ankle = pose.landmarks[_ankleJoint(side)];
    final nose = pose.landmarks[PoseJoint.nose];

    // Check D: body horizontal and in frame.
    final dxTorso = (hip.x - shoulder.x).abs();
    final dyTorso = (hip.y - shoulder.y).abs();
    final torsoLength = math.sqrt(dxTorso * dxTorso + dyTorso * dyTorso);
    final torsoAngle = torsoLength > 1e-6
        ? math.atan2(dyTorso, dxTorso) * (180.0 / math.pi)
        : null;
    final isHorizontal =
        torsoAngle != null && torsoAngle <= maxTorsoAngleFromHorizontal;

    final bodyInFrame = isHorizontal
        ? const PushUpCheckStatus(label: 'Body in frame', passed: true)
        : const PushUpCheckStatus(
            label: 'Body in frame',
            passed: false,
            cue: 'Get into push-up position',
          );

    // Check A: arms straight (elbow angle > 160°).
    final rawElbow = JointAngleCalculator.calculateAngle(
      shoulder,
      elbow,
      wrist,
      minConfidence: minConfidence,
    );
    final elbowAngle = _elbowSmoother.add(rawElbow);
    final armsStraight = elbowAngle != null && elbowAngle > minStraightElbowDegrees
        ? const PushUpCheckStatus(label: 'Arms straight', passed: true)
        : const PushUpCheckStatus(
            label: 'Arms straight',
            passed: false,
            cue: 'Straighten your arms',
          );

    // Facing direction: use nose if confident, else shoulder relative to hip.
    // +1 => head is on the right side of the frame (facing right).
    // -1 => head is on the left side of the frame (facing left).
    final headRef = (nose != null && nose.likelihood >= minConfidence)
        ? nose
        : shoulder;
    final facingRight = headRef.x >= hip.x;
    final facingSign = facingRight ? 1.0 : -1.0;

    // Check B: hands under shoulders (wrist.x vs shoulder.x / torsoLength).
    final rawOffset = torsoLength > 1e-6
        ? ((wrist.x - shoulder.x) * facingSign) / torsoLength
        : null;
    final wristOffset = _wristOffsetSmoother.add(rawOffset);

    final PushUpCheckStatus handsUnderShoulders;
    if (wristOffset == null) {
      handsUnderShoulders = const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (wristOffset > maxWristOffsetRatio) {
      handsUnderShoulders = const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: false,
        cue: 'Move hands back',
      );
    } else if (wristOffset < -maxWristOffsetRatio) {
      handsUnderShoulders = const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: false,
        cue: 'Move hands forward',
      );
    } else {
      handsUnderShoulders = const PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: true,
      );
    }

    // Check C: back straight (shoulder-hip-ankle angle > 160°).
    // In upright image coords (+y downward):
    //   hip.y > lineY => sagging below shoulder-ankle line => "Lift your hips"
    //   hip.y < lineY => piking above shoulder-ankle line  => "Lower your hips"
    final hasAnkle = ankle != null && ankle.likelihood >= minConfidence;
    final rawBack = hasAnkle
        ? JointAngleCalculator.calculateAngle(
            shoulder,
            hip,
            ankle,
            minConfidence: minConfidence,
          )
        : null;
    final backAngle = _backSmoother.add(rawBack);

    final PushUpCheckStatus backStraight;
    if (!hasAnkle || backAngle == null) {
      backStraight = const PushUpCheckStatus(
        label: 'Back straight',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (backAngle > minStraightBackDegrees) {
      backStraight = const PushUpCheckStatus(
        label: 'Back straight',
        passed: true,
      );
    } else {
      final dx = ankle.x - shoulder.x;
      double signedDeviation = 0;
      if (dx.abs() > 1e-6) {
        final t = (hip.x - shoulder.x) / dx;
        final lineY = shoulder.y + t * (ankle.y - shoulder.y);
        signedDeviation = hip.y - lineY;
      }
      final cue = signedDeviation >= 0 ? 'Lift your hips' : 'Lower your hips';
      backStraight = PushUpCheckStatus(
        label: 'Back straight',
        passed: false,
        cue: cue,
      );
    }

    return PushUpFormCheckResult(
      armsStraight: armsStraight,
      handsUnderShoulders: handsUnderShoulders,
      backStraight: backStraight,
      bodyInFrame: bodyInFrame,
      elbowAngle: elbowAngle,
      backAngle: backAngle,
      wristOffsetRatio: wristOffset,
      facingRight: facingRight,
    );
  }

  /// Clears smoothing history.
  void reset() {
    _elbowSmoother.reset();
    _backSmoother.reset();
    _wristOffsetSmoother.reset();
  }

  BodySide? _selectBestSide(PoseDetectionResult pose) {
    final leftScore = _sideScore(pose, BodySide.left);
    final rightScore = _sideScore(pose, BodySide.right);
    if (leftScore == null && rightScore == null) return null;
    if (rightScore == null) return BodySide.left;
    if (leftScore == null) return BodySide.right;
    return leftScore >= rightScore ? BodySide.left : BodySide.right;
  }

  double? _sideScore(PoseDetectionResult pose, BodySide side) {
    final s = pose.landmarks[_shoulderJoint(side)];
    final e = pose.landmarks[_elbowJoint(side)];
    final w = pose.landmarks[_wristJoint(side)];
    final h = pose.landmarks[_hipJoint(side)];
    if (s == null || e == null || w == null || h == null) return null;
    if (s.likelihood < minConfidence ||
        e.likelihood < minConfidence ||
        w.likelihood < minConfidence ||
        h.likelihood < minConfidence) {
      return null;
    }
    final a = pose.landmarks[_ankleJoint(side)];
    final ankleBonus = (a != null && a.likelihood >= minConfidence)
        ? a.likelihood * 0.1
        : 0.0;
    return ((s.likelihood + e.likelihood + w.likelihood + h.likelihood) / 4.0) +
        ankleBonus;
  }

  PushUpFormCheckResult _allMissing({required String cue}) {
    return PushUpFormCheckResult(
      armsStraight: PushUpCheckStatus(
        label: 'Arms straight',
        passed: false,
        cue: cue,
      ),
      handsUnderShoulders: PushUpCheckStatus(
        label: 'Hands under shoulders',
        passed: false,
        cue: cue,
      ),
      backStraight: PushUpCheckStatus(
        label: 'Back straight',
        passed: false,
        cue: cue,
      ),
      bodyInFrame: PushUpCheckStatus(
        label: 'Body in frame',
        passed: false,
        cue: cue,
      ),
    );
  }

  PoseJoint _shoulderJoint(BodySide side) => side == BodySide.left
      ? PoseJoint.leftShoulder
      : PoseJoint.rightShoulder;

  PoseJoint _elbowJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftElbow : PoseJoint.rightElbow;

  PoseJoint _wristJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftWrist : PoseJoint.rightWrist;

  PoseJoint _hipJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftHip : PoseJoint.rightHip;

  PoseJoint _ankleJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftAnkle : PoseJoint.rightAnkle;
}
