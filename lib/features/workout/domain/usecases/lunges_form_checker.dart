import 'dart:math' as math;

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../entities/lunges_form_check.dart';
import 'angle_smoother.dart';
import 'pose_posture_helper.dart';

/// Pure-Dart lunges starting-position form checker for portrait side view.
///
/// Validates four checks with smoothed metrics so the checklist does not
/// flicker:
/// 1. Full body in frame side view (shoulder/hip/knee/ankle visible, upright,
///    and shoulders aligned side-on when both are visible)
/// 2. Torso upright (lean from vertical `<= 25°`)
/// 3. Front knee roughly over ankle (normalized forward offset `<= 0.35`,
///    backward offset `>= -0.45`)
/// 4. Back knee going down (back knee angle `<= 155°` and below hip)
class LungesFormChecker {
  LungesFormChecker({
    this.minConfidence = PosePostureHelper.liveMinConfidence,
    this.maxSetupTorsoLeanDegrees = 45.0,
    this.maxTorsoLeanDegrees = 25.0,
    this.maxKneePastAnkleRatio = 0.35,
    this.minKneeOverAnkleRatio = -0.45,
    this.maxBackKneeAngleDegrees = 155.0,
    this.maxShoulderWidthRatio = 0.65,
    double smoothingAlpha = 0.35,
  }) : _frontKneeSmoother = AngleSmoother(alpha: smoothingAlpha),
       _backKneeSmoother = AngleSmoother(alpha: smoothingAlpha),
       _torsoLeanSmoother = AngleSmoother(alpha: smoothingAlpha),
       _kneeOffsetSmoother = AngleSmoother(alpha: smoothingAlpha);

  final double minConfidence;

  /// Maximum torso lean from vertical allowed for "standing in side view".
  final double maxSetupTorsoLeanDegrees;

  /// Maximum torso lean from vertical allowed for "Torso upright".
  final double maxTorsoLeanDegrees;

  /// Maximum forward knee offset past ankle normalized by shin length.
  final double maxKneePastAnkleRatio;

  /// Maximum backward knee offset behind ankle normalized by shin length.
  final double minKneeOverAnkleRatio;

  /// Maximum back knee angle (hip–knee–ankle) considered "going down".
  final double maxBackKneeAngleDegrees;

  /// Maximum `|leftShoulder.x - rightShoulder.x| / torsoLength` when both
  /// shoulders are confident, distinguishing side view from front-on view.
  final double maxShoulderWidthRatio;

  final AngleSmoother _frontKneeSmoother;
  final AngleSmoother _backKneeSmoother;
  final AngleSmoother _torsoLeanSmoother;
  final AngleSmoother _kneeOffsetSmoother;

  /// Evaluates [pose] and returns one pass/fail status + cue per check.
  LungesFormCheckResult check(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      return _allMissing(cue: 'Step into frame');
    }

    final frontSide = _selectBestSide(pose);
    if (frontSide == null) {
      return _allMissing(cue: 'Step into frame');
    }

    final backSide = frontSide == BodySide.left
        ? BodySide.right
        : BodySide.left;

    final shoulder = pose.landmarks[_shoulderJoint(frontSide)]!;
    final hip = pose.landmarks[_hipJoint(frontSide)]!;
    final knee = pose.landmarks[_kneeJoint(frontSide)]!;
    final ankle = pose.landmarks[_ankleJoint(frontSide)]!;
    final footIndex = pose.landmarks[_footIndexJoint(frontSide)];
    final nose = pose.landmarks[PoseJoint.nose];

    final dxTorso = (hip.x - shoulder.x).abs();
    final dyTorso = (hip.y - shoulder.y).abs();
    final torsoLength = math.sqrt(dxTorso * dxTorso + dyTorso * dyTorso);

    final rawTorsoLean = torsoLength > 1e-6
        ? math.atan2(dxTorso, dyTorso) * (180.0 / math.pi)
        : null;
    final torsoLean = _torsoLeanSmoother.add(rawTorsoLean);

    // Check 1: Full body in frame side view.
    final isUprightEnough =
        torsoLean != null && torsoLean <= maxSetupTorsoLeanDegrees;

    final leftShoulder = pose.landmarks[PoseJoint.leftShoulder];
    final rightShoulder = pose.landmarks[PoseJoint.rightShoulder];
    final bothShouldersVisible =
        leftShoulder != null &&
        rightShoulder != null &&
        leftShoulder.likelihood >= minConfidence &&
        rightShoulder.likelihood >= minConfidence &&
        torsoLength > 1e-6;
    final isSideView =
        !bothShouldersVisible ||
        ((leftShoulder.x - rightShoulder.x).abs() / torsoLength) <=
            maxShoulderWidthRatio;

    final LungesCheckStatus bodyInFrame;
    if (!isUprightEnough) {
      bodyInFrame = const LungesCheckStatus(
        label: 'Full body (side view)',
        passed: false,
        cue: 'Stand tall in side view',
      );
    } else if (!isSideView) {
      bodyInFrame = const LungesCheckStatus(
        label: 'Full body (side view)',
        passed: false,
        cue: 'Turn sideways to camera',
      );
    } else {
      bodyInFrame = const LungesCheckStatus(
        label: 'Full body (side view)',
        passed: true,
      );
    }

    // Check 2: Torso upright.
    final LungesCheckStatus torsoUpright;
    if (torsoLean != null && torsoLean <= maxTorsoLeanDegrees) {
      torsoUpright = const LungesCheckStatus(
        label: 'Torso upright',
        passed: true,
      );
    } else {
      torsoUpright = const LungesCheckStatus(
        label: 'Torso upright',
        passed: false,
        cue: 'Keep your torso upright',
      );
    }

    // Front knee angle (smoothed for telemetry).
    final rawFrontKnee = JointAngleCalculator.calculateAngle(
      hip,
      knee,
      ankle,
      minConfidence: minConfidence,
    );
    final frontKneeAngle = _frontKneeSmoother.add(rawFrontKnee);

    // Facing direction: +1 facing right, -1 facing left.
    final backAnkle = pose.landmarks[_ankleJoint(backSide)];
    final dxShin = knee.x - ankle.x;
    final dyShin = knee.y - ankle.y;
    final shinLength = math.sqrt(dxShin * dxShin + dyShin * dyShin);

    final bool facingRight;
    if (footIndex != null &&
        footIndex.likelihood >= minConfidence &&
        shinLength > 1e-6 &&
        (footIndex.x - ankle.x).abs() > shinLength * 0.05) {
      facingRight = footIndex.x >= ankle.x;
    } else if (nose != null &&
        nose.likelihood >= minConfidence &&
        torsoLength > 1e-6 &&
        (nose.x - shoulder.x).abs() > torsoLength * 0.05) {
      facingRight = nose.x >= shoulder.x;
    } else if (backAnkle != null &&
        backAnkle.likelihood >= minConfidence &&
        shinLength > 1e-6 &&
        (ankle.x - backAnkle.x).abs() > shinLength * 0.1) {
      facingRight = ankle.x >= backAnkle.x;
    } else if (shinLength > 1e-6 && (knee.x - hip.x).abs() > shinLength * 0.05) {
      facingRight = knee.x >= hip.x;
    } else {
      facingRight = true;
    }
    final facingSign = facingRight ? 1.0 : -1.0;

    // Check 3: Front knee roughly over ankle (not far past toes).
    final rawOffset = shinLength > 1e-6
        ? ((knee.x - ankle.x) * facingSign) / shinLength
        : null;
    final kneeOffset = _kneeOffsetSmoother.add(rawOffset);

    final LungesCheckStatus kneeOverAnkle;
    if (kneeOffset == null) {
      kneeOverAnkle = const LungesCheckStatus(
        label: 'Front knee over ankle',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (kneeOffset > maxKneePastAnkleRatio) {
      kneeOverAnkle = const LungesCheckStatus(
        label: 'Front knee over ankle',
        passed: false,
        cue: 'Keep knee over ankle',
      );
    } else if (kneeOffset < minKneeOverAnkleRatio) {
      kneeOverAnkle = const LungesCheckStatus(
        label: 'Front knee over ankle',
        passed: false,
        cue: 'Shift weight slightly forward',
      );
    } else {
      kneeOverAnkle = const LungesCheckStatus(
        label: 'Front knee over ankle',
        passed: true,
      );
    }

    // Check 4: Back knee going down.
    final backHip = pose.landmarks[_hipJoint(backSide)];
    final backKnee = pose.landmarks[_kneeJoint(backSide)];
    final hasBackLeg =
        backHip != null &&
        backKnee != null &&
        backAnkle != null &&
        backHip.likelihood >= minConfidence &&
        backKnee.likelihood >= minConfidence &&
        backAnkle.likelihood >= minConfidence;

    final rawBackKnee = hasBackLeg
        ? JointAngleCalculator.calculateAngle(
            backHip,
            backKnee,
            backAnkle,
            minConfidence: minConfidence,
          )
        : null;
    final backKneeAngle = _backKneeSmoother.add(rawBackKnee);

    final LungesCheckStatus backKneeDown;
    if (!hasBackLeg || backKneeAngle == null) {
      backKneeDown = const LungesCheckStatus(
        label: 'Back knee going down',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (backKneeAngle <= maxBackKneeAngleDegrees &&
        backKnee.y > backHip.y) {
      backKneeDown = const LungesCheckStatus(
        label: 'Back knee going down',
        passed: true,
      );
    } else {
      backKneeDown = const LungesCheckStatus(
        label: 'Back knee going down',
        passed: false,
        cue: 'Lower your back knee',
      );
    }

    return LungesFormCheckResult(
      bodyInFrame: bodyInFrame,
      torsoUpright: torsoUpright,
      kneeOverAnkle: kneeOverAnkle,
      backKneeDown: backKneeDown,
      frontKneeAngle: frontKneeAngle,
      backKneeAngle: backKneeAngle,
      torsoLeanDegrees: torsoLean,
      kneeOverAnkleRatio: kneeOffset,
      frontSide: frontSide,
      facingRight: facingRight,
    );
  }

  /// Clears smoothing history.
  void reset() {
    _frontKneeSmoother.reset();
    _backKneeSmoother.reset();
    _torsoLeanSmoother.reset();
    _kneeOffsetSmoother.reset();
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
    final h = pose.landmarks[_hipJoint(side)];
    final k = pose.landmarks[_kneeJoint(side)];
    final a = pose.landmarks[_ankleJoint(side)];
    if (s == null || h == null || k == null || a == null) return null;
    if (s.likelihood < minConfidence ||
        h.likelihood < minConfidence ||
        k.likelihood < minConfidence ||
        a.likelihood < minConfidence) {
      return null;
    }
    return (s.likelihood + h.likelihood + k.likelihood + a.likelihood) / 4.0;
  }

  LungesFormCheckResult _allMissing({required String cue}) {
    return LungesFormCheckResult(
      bodyInFrame: LungesCheckStatus(
        label: 'Full body (side view)',
        passed: false,
        cue: cue,
      ),
      torsoUpright: LungesCheckStatus(
        label: 'Torso upright',
        passed: false,
        cue: cue,
      ),
      kneeOverAnkle: LungesCheckStatus(
        label: 'Front knee over ankle',
        passed: false,
        cue: cue,
      ),
      backKneeDown: LungesCheckStatus(
        label: 'Back knee going down',
        passed: false,
        cue: cue,
      ),
    );
  }

  PoseJoint _shoulderJoint(BodySide side) => side == BodySide.left
      ? PoseJoint.leftShoulder
      : PoseJoint.rightShoulder;

  PoseJoint _hipJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftHip : PoseJoint.rightHip;

  PoseJoint _kneeJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftKnee : PoseJoint.rightKnee;

  PoseJoint _ankleJoint(BodySide side) =>
      side == BodySide.left ? PoseJoint.leftAnkle : PoseJoint.rightAnkle;

  PoseJoint _footIndexJoint(BodySide side) => side == BodySide.left
      ? PoseJoint.leftFootIndex
      : PoseJoint.rightFootIndex;
}
