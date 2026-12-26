import 'dart:math' as math;

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../entities/high_knees_form_check.dart';
import 'pose_posture_helper.dart';

/// Pure-Dart high knees starting-position form checker for portrait front or
/// slight side view.
///
/// Validates three checks before counting begins:
/// 1. Full body in frame (shoulders, hips, knees, ankles visible)
/// 2. Both legs visible (left & right hip, knee, and ankle confident)
/// 3. Standing straight (torso lean from vertical `<= 25°`)
class HighKneesFormChecker {
  HighKneesFormChecker({
    this.minConfidence = PosePostureHelper.liveMinConfidence,
    this.maxTorsoLeanDegrees = 25.0,
  });

  final double minConfidence;
  final double maxTorsoLeanDegrees;

  /// Evaluates [pose] and returns one pass/fail status + cue per check.
  HighKneesFormCheckResult check(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      return _allMissing(cue: 'Step into frame');
    }

    bool ok(dynamic pt) =>
        pt != null &&
        pt.likelihood >= minConfidence &&
        pt.x.isFinite &&
        pt.y.isFinite;

    final ls = pose.landmarks[PoseJoint.leftShoulder];
    final rs = pose.landmarks[PoseJoint.rightShoulder];
    final lh = pose.landmarks[PoseJoint.leftHip];
    final rh = pose.landmarks[PoseJoint.rightHip];
    final lk = pose.landmarks[PoseJoint.leftKnee];
    final rk = pose.landmarks[PoseJoint.rightKnee];
    final la = pose.landmarks[PoseJoint.leftAnkle];
    final ra = pose.landmarks[PoseJoint.rightAnkle];

    final hasShoulders = ok(ls) && ok(rs);
    final hasAnyTorso = (ok(ls) && ok(lh)) || (ok(rs) && ok(rh));
    final bothLegsOk =
        ok(lh) && ok(rh) && ok(lk) && ok(rk) && ok(la) && ok(ra);

    // Check 1: Full body in frame.
    final fullBodyOk = hasAnyTorso && bothLegsOk && (hasShoulders || ok(ls) || ok(rs));
    final bodyInFrame = fullBodyOk
        ? const HighKneesCheckStatus(
            label: 'Full body in frame',
            passed: true,
          )
        : const HighKneesCheckStatus(
            label: 'Full body in frame',
            passed: false,
            cue: 'Step back so full body shows',
          );

    // Check 2: Both legs clearly visible.
    final bothLegsVisible = bothLegsOk
        ? const HighKneesCheckStatus(
            label: 'Both legs visible',
            passed: true,
          )
        : const HighKneesCheckStatus(
            label: 'Both legs visible',
            passed: false,
            cue: 'Keep both legs in view',
          );

    // Check 3: Standing straight (torso lean <= maxTorsoLeanDegrees).
    double? torsoLean;
    if (ok(ls) && ok(rs) && ok(lh) && ok(rh)) {
      final msx = (ls!.x + rs!.x) / 2.0;
      final msy = (ls.y + rs.y) / 2.0;
      final mhx = (lh!.x + rh!.x) / 2.0;
      final mhy = (lh.y + rh.y) / 2.0;
      final dx = (mhx - msx).abs();
      final dy = (mhy - msy).abs();
      if (dx + dy > 1e-3) {
        torsoLean = math.atan2(dx, dy) * (180.0 / math.pi);
      }
    } else if (ok(ls) && ok(lh)) {
      final dx = (lh!.x - ls!.x).abs();
      final dy = (lh.y - ls.y).abs();
      if (dx + dy > 1e-3) {
        torsoLean = math.atan2(dx, dy) * (180.0 / math.pi);
      }
    } else if (ok(rs) && ok(rh)) {
      final dx = (rh!.x - rs!.x).abs();
      final dy = (rh.y - rs.y).abs();
      if (dx + dy > 1e-3) {
        torsoLean = math.atan2(dx, dy) * (180.0 / math.pi);
      }
    }

    final HighKneesCheckStatus standingStraight;
    if (torsoLean == null) {
      standingStraight = const HighKneesCheckStatus(
        label: 'Standing straight',
        passed: false,
        cue: 'Step into frame',
      );
    } else if (torsoLean <= maxTorsoLeanDegrees) {
      standingStraight = const HighKneesCheckStatus(
        label: 'Standing straight',
        passed: true,
      );
    } else {
      standingStraight = const HighKneesCheckStatus(
        label: 'Standing straight',
        passed: false,
        cue: 'Stand up straight',
      );
    }

    return HighKneesFormCheckResult(
      bodyInFrame: bodyInFrame,
      bothLegsVisible: bothLegsVisible,
      standingStraight: standingStraight,
      torsoLeanDegrees: torsoLean,
    );
  }

  HighKneesFormCheckResult _allMissing({required String cue}) {
    return HighKneesFormCheckResult(
      bodyInFrame: HighKneesCheckStatus(
        label: 'Full body in frame',
        passed: false,
        cue: cue,
      ),
      bothLegsVisible: HighKneesCheckStatus(
        label: 'Both legs visible',
        passed: false,
        cue: cue,
      ),
      standingStraight: HighKneesCheckStatus(
        label: 'Standing straight',
        passed: false,
        cue: cue,
      ),
    );
  }
}
