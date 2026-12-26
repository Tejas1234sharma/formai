import 'dart:math' as math;

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../entities/jumping_jacks_form_check.dart';
import 'pose_posture_helper.dart';

/// Pure-Dart jumping jacks starting-position form checker for portrait front view.
///
/// Validates three checks before live counting starts:
/// 1. Full body in frame front view (nose, both shoulders, both hips, both
///    ankles confident; upright torso; shoulders facing camera)
/// 2. Both arms and legs clearly visible (both elbows, wrists, knees, ankles)
/// 3. Enough space around body (horizontal side margins on both sides and
///    shoulders not filling too much of the frame width)
class JumpingJacksFormChecker {
  JumpingJacksFormChecker({
    this.minConfidence = PosePostureHelper.liveMinConfidence,
    this.minFrontShoulderRatio = 0.40,
    this.maxTorsoLeanDegrees = 30.0,
    this.minSideMarginRatio = 0.10,
    this.maxShoulderFrameWidthRatio = 0.45,
    this.minVerticalMarginRatio = 0.04,
  });

  final double minConfidence;

  /// Minimum `|leftShoulder.x - rightShoulder.x| / torsoLength` for front view.
  final double minFrontShoulderRatio;

  /// Maximum torso lean from vertical allowed in setup.
  final double maxTorsoLeanDegrees;

  /// Minimum horizontal margin on each side relative to displayed frame width.
  final double minSideMarginRatio;

  /// Maximum shoulder width relative to displayed frame width so overhead
  /// arms and wide legs stay inside frame.
  final double maxShoulderFrameWidthRatio;

  /// Minimum top/bottom margin relative to displayed frame height.
  final double minVerticalMarginRatio;

  /// Evaluates [pose] and returns one pass/fail status + cue per check.
  JumpingJacksFormCheckResult check(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      return _allMissing(cue: 'Step into frame');
    }

    final nose = pose.landmarks[PoseJoint.nose];
    final leftShoulder = pose.landmarks[PoseJoint.leftShoulder];
    final rightShoulder = pose.landmarks[PoseJoint.rightShoulder];
    final leftElbow = pose.landmarks[PoseJoint.leftElbow];
    final rightElbow = pose.landmarks[PoseJoint.rightElbow];
    final leftWrist = pose.landmarks[PoseJoint.leftWrist];
    final rightWrist = pose.landmarks[PoseJoint.rightWrist];
    final leftHip = pose.landmarks[PoseJoint.leftHip];
    final rightHip = pose.landmarks[PoseJoint.rightHip];
    final leftKnee = pose.landmarks[PoseJoint.leftKnee];
    final rightKnee = pose.landmarks[PoseJoint.rightKnee];
    final leftAnkle = pose.landmarks[PoseJoint.leftAnkle];
    final rightAnkle = pose.landmarks[PoseJoint.rightAnkle];

    bool ok(dynamic pt) =>
        pt != null &&
        pt.likelihood >= minConfidence &&
        pt.x.isFinite &&
        pt.y.isFinite;

    // Check 1: Full body in frame (front view).
    final hasCoreBody =
        ok(nose) &&
        ok(leftShoulder) &&
        ok(rightShoulder) &&
        ok(leftHip) &&
        ok(rightHip) &&
        ok(leftAnkle) &&
        ok(rightAnkle);

    if (!hasCoreBody) {
      return JumpingJacksFormCheckResult(
        bodyInFrame: const JumpingJacksCheckStatus(
          label: 'Full body (front view)',
          passed: false,
          cue: 'Step back so full body shows',
        ),
        limbsVisible: JumpingJacksCheckStatus(
          label: 'Arms & legs visible',
          passed:
              ok(leftElbow) &&
              ok(rightElbow) &&
              ok(leftWrist) &&
              ok(rightWrist) &&
              ok(leftKnee) &&
              ok(rightKnee) &&
              ok(leftAnkle) &&
              ok(rightAnkle),
          cue: 'Keep arms and legs in view',
        ),
        enoughSpace: const JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: false,
          cue: 'Step 2–3 meters back',
        ),
      );
    }

    final midShoulderX = (leftShoulder!.x + rightShoulder!.x) / 2.0;
    final midShoulderY = (leftShoulder.y + rightShoulder.y) / 2.0;
    final midHipX = (leftHip!.x + rightHip!.x) / 2.0;
    final midHipY = (leftHip.y + rightHip.y) / 2.0;
    final dxTorso = (midHipX - midShoulderX).abs();
    final dyTorso = (midHipY - midShoulderY).abs();
    final torsoLength = math.sqrt(dxTorso * dxTorso + dyTorso * dyTorso);
    final torsoLean = torsoLength > 1e-3
        ? math.atan2(dxTorso, dyTorso) * (180.0 / math.pi)
        : 90.0;
    final shoulderWidth = (leftShoulder.x - rightShoulder.x).abs();
    final shoulderWidthRatio = torsoLength > 1e-3
        ? shoulderWidth / torsoLength
        : 0.0;

    final JumpingJacksCheckStatus bodyInFrame;
    if (torsoLean > maxTorsoLeanDegrees) {
      bodyInFrame = const JumpingJacksCheckStatus(
        label: 'Full body (front view)',
        passed: false,
        cue: 'Stand upright facing camera',
      );
    } else if (shoulderWidthRatio < minFrontShoulderRatio) {
      bodyInFrame = const JumpingJacksCheckStatus(
        label: 'Full body (front view)',
        passed: false,
        cue: 'Face the camera front-on',
      );
    } else {
      bodyInFrame = const JumpingJacksCheckStatus(
        label: 'Full body (front view)',
        passed: true,
      );
    }

    // Check 2: Both arms and legs clearly visible.
    final allLimbsVisible =
        ok(leftElbow) &&
        ok(rightElbow) &&
        ok(leftWrist) &&
        ok(rightWrist) &&
        ok(leftKnee) &&
        ok(rightKnee) &&
        ok(leftAnkle) &&
        ok(rightAnkle);

    final limbsVisible = allLimbsVisible
        ? const JumpingJacksCheckStatus(
            label: 'Arms & legs visible',
            passed: true,
          )
        : const JumpingJacksCheckStatus(
            label: 'Arms & legs visible',
            passed: false,
            cue: 'Keep arms and legs in view',
          );

    // Check 3: Enough space around body (left/right margins + distance).
    final frameW = pose.swapDimensionsForRotation
        ? pose.imageHeight
        : pose.imageWidth;
    final frameH = pose.swapDimensionsForRotation
        ? pose.imageWidth
        : pose.imageHeight;

    final JumpingJacksCheckStatus enoughSpace;
    double? minMarginRatio;

    if (frameW <= 0 || frameH <= 0) {
      enoughSpace = const JumpingJacksCheckStatus(
        label: 'Space around body',
        passed: false,
        cue: 'Step 2–3 meters back',
      );
    } else {
      final xs = <double>[
        leftShoulder.x,
        rightShoulder.x,
        leftAnkle!.x,
        rightAnkle!.x,
        if (ok(leftWrist)) leftWrist!.x,
        if (ok(rightWrist)) rightWrist!.x,
      ];
      final ys = <double>[
        nose!.y,
        leftAnkle.y,
        rightAnkle.y,
        if (ok(leftWrist)) leftWrist!.y,
        if (ok(rightWrist)) rightWrist!.y,
      ];

      final minX = xs.reduce(math.min);
      final maxX = xs.reduce(math.max);
      final minY = ys.reduce(math.min);
      final maxY = ys.reduce(math.max);

      final leftMargin = minX / frameW;
      final rightMargin = (frameW - maxX) / frameW;
      final topMargin = minY / frameH;
      final bottomMargin = (frameH - maxY) / frameH;
      minMarginRatio = math.min(leftMargin, rightMargin);
      final shoulderFrameRatio = shoulderWidth / frameW;

      if (shoulderFrameRatio > maxShoulderFrameWidthRatio) {
        enoughSpace = const JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: false,
          cue: 'Step back for more space',
        );
      } else if (minMarginRatio < minSideMarginRatio) {
        enoughSpace = const JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: false,
          cue: 'Center yourself with side space',
        );
      } else if (topMargin < minVerticalMarginRatio ||
          bottomMargin < minVerticalMarginRatio) {
        enoughSpace = const JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: false,
          cue: 'Step back so full body fits',
        );
      } else {
        enoughSpace = const JumpingJacksCheckStatus(
          label: 'Space around body',
          passed: true,
        );
      }
    }

    return JumpingJacksFormCheckResult(
      bodyInFrame: bodyInFrame,
      limbsVisible: limbsVisible,
      enoughSpace: enoughSpace,
      shoulderWidthRatio: shoulderWidthRatio,
      minSideMarginRatio: minMarginRatio,
    );
  }

  JumpingJacksFormCheckResult _allMissing({required String cue}) {
    return JumpingJacksFormCheckResult(
      bodyInFrame: JumpingJacksCheckStatus(
        label: 'Full body (front view)',
        passed: false,
        cue: cue,
      ),
      limbsVisible: JumpingJacksCheckStatus(
        label: 'Arms & legs visible',
        passed: false,
        cue: cue,
      ),
      enoughSpace: JumpingJacksCheckStatus(
        label: 'Space around body',
        passed: false,
        cue: cue,
      ),
    );
  }
}
