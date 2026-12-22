import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/body_side.dart';
import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../../pose/domain/entities/pose_joint.dart';
import '../../../pose/domain/usecases/joint_angle_calculator.dart';
import '../../domain/entities/push_up_form_check.dart';
import '../../domain/entities/push_up_state.dart';
import '../../domain/entities/workout_exercise.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/pose_posture_helper.dart';
import '../../domain/usecases/push_up_form_checker.dart';
import '../../domain/usecases/push_up_rep_counter.dart';
import '../../domain/usecases/push_up_setup_flow.dart';

part 'push_up_tracker_controller.g.dart';

/// Holds the currently selected live-tracked exercise on the `/pose` screen.
///
/// Kept alive so selecting an exercise from the detail screen persists into
/// the `/pose` route when navigating.
@Riverpod(keepAlive: true)
class SelectedExercise extends _$SelectedExercise {
  @override
  WorkoutExercise build() => WorkoutExercise.squat;

  void select(WorkoutExercise exercise) {
    if (state != exercise) {
      state = exercise;
    }
  }
}

/// Connects live [PoseDetectionResult] frames to [PushUpFormChecker],
/// [PushUpSetupFlow], [AdaptiveAngleSmoother], and [PushUpRepCounter].
@riverpod
class PushUpTrackerController extends _$PushUpTrackerController {
  static const double _armMinConfidence = 0.55;

  final PushUpFormChecker _formChecker = PushUpFormChecker();
  final PushUpSetupFlow _setupFlow = PushUpSetupFlow();

  late final PushUpRepCounter _counter = PushUpRepCounter(
    confirmationFrames: 2,
    bottomConfirmationFrames: 1,
    minRepDuration: const Duration(milliseconds: 550),
    onAttemptComplete: _logAttempt,
  );
  final AdaptiveAngleSmoother _smoother = AdaptiveAngleSmoother(
    minAlpha: 0.35,
    maxAlpha: 0.85,
    lowDeltaDegrees: 8.0,
    highDeltaDegrees: 25.0,
  );
  String? _lastActiveSide;

  @override
  PushUpSnapshot build() {
    _formChecker.reset();
    _setupFlow.reset();
    _counter.reset();
    _smoother.reset();
    _lastActiveSide = null;
    return PushUpSnapshot(
      repCount: 0,
      phase: PushUpPhase.up,
      feedback: PushUpFeedback.ready,
      isTracking: false,
      setupPhase: PushUpSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final formResult = _formChecker.check(pose);
    final setupUpdate = _setupFlow.update(formResult);

    if (pose == null || pose.landmarks.isEmpty) {
      state = PushUpSnapshot(
        repCount: _counter.snapshot.repCount,
        phase: _counter.snapshot.phase,
        feedback: PushUpFeedback.noPerson,
        isTracking: false,
        debugMetrics: const PushUpDebugMetrics(),
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    final arm = PushUpRepCounter.selectBestArm(
      pose,
      minConfidence: _armMinConfidence,
    );
    _lastActiveSide = arm.side;

    final alignment = _extractBestAlignment(pose);
    final baseMetrics = PushUpDebugMetrics(
      leftElbowAngle: arm.leftElbowAngle,
      rightElbowAngle: arm.rightElbowAngle,
      activeSide: arm.side,
      alignmentAngle: alignment,
      leftShoulderConf: pose.landmarks[PoseJoint.leftShoulder]?.likelihood,
      leftElbowConf: pose.landmarks[PoseJoint.leftElbow]?.likelihood,
      leftWristConf: pose.landmarks[PoseJoint.leftWrist]?.likelihood,
      leftHipConf: pose.landmarks[PoseJoint.leftHip]?.likelihood,
      rightShoulderConf: pose.landmarks[PoseJoint.rightShoulder]?.likelihood,
      rightElbowConf: pose.landmarks[PoseJoint.rightElbow]?.likelihood,
      rightWristConf: pose.landmarks[PoseJoint.rightWrist]?.likelihood,
      rightHipConf: pose.landmarks[PoseJoint.rightHip]?.likelihood,
      attemptMinElbow: _counter.attemptMinElbow,
      attemptMaxElbow: _counter.attemptMaxElbow,
    );

    // Do NOT count reps until the form check & 3..2..1 countdown complete.
    if (setupUpdate.phase != PushUpSetupPhase.counting) {
      final setupFeedback = setupUpdate.phase == PushUpSetupPhase.readyCountdown
          ? PushUpFeedback.ready
          : (formResult.bodyInFrame.passed
                ? PushUpFeedback.ready
                : PushUpFeedback.notInPosition);
      state = PushUpSnapshot(
        repCount: 0,
        phase: PushUpPhase.up,
        feedback: setupFeedback,
        isTracking: arm.angle != null,
        elbowAngle: formResult.elbowAngle ?? arm.angle,
        debugMetrics: baseMetrics,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    if (!PosePostureHelper.isPushUpPosition(pose)) {
      _smoother.reset();
      final updated = _counter.update(
        null,
        isInPosition: false,
        debugMetrics: baseMetrics,
      );
      state = _withSetup(updated, baseMetrics, formResult, setupUpdate);
      return;
    }

    if (arm.angle == null) {
      final updated = _counter.update(
        null,
        lowConfidence: true,
        debugMetrics: baseMetrics,
      );
      state = _withSetup(updated, baseMetrics, formResult, setupUpdate);
      return;
    }

    final smoothedAngle = _smoother.add(arm.angle);
    final updated = _counter.update(smoothedAngle, debugMetrics: baseMetrics);
    state = _withSetup(updated, baseMetrics, formResult, setupUpdate);
  }

  /// Resets the rep counter, state machine, smoothing filter, and setup phase.
  void reset() {
    _formChecker.reset();
    _setupFlow.reset();
    _smoother.reset();
    _counter.reset();
    _lastActiveSide = null;
    state = PushUpSnapshot(
      repCount: 0,
      phase: PushUpPhase.up,
      feedback: PushUpFeedback.ready,
      isTracking: false,
      setupPhase: PushUpSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  PushUpSnapshot _withSetup(
    PushUpSnapshot updated,
    PushUpDebugMetrics baseMetrics,
    PushUpFormCheckResult formResult,
    PushUpSetupFlowUpdate setupUpdate,
  ) {
    return PushUpSnapshot(
      repCount: updated.repCount,
      phase: updated.phase,
      feedback: updated.feedback,
      isTracking: updated.isTracking,
      elbowAngle: updated.elbowAngle,
      debugMetrics: PushUpDebugMetrics(
        leftElbowAngle: baseMetrics.leftElbowAngle,
        rightElbowAngle: baseMetrics.rightElbowAngle,
        activeSide: baseMetrics.activeSide,
        alignmentAngle: baseMetrics.alignmentAngle,
        leftShoulderConf: baseMetrics.leftShoulderConf,
        leftElbowConf: baseMetrics.leftElbowConf,
        leftWristConf: baseMetrics.leftWristConf,
        leftHipConf: baseMetrics.leftHipConf,
        rightShoulderConf: baseMetrics.rightShoulderConf,
        rightElbowConf: baseMetrics.rightElbowConf,
        rightWristConf: baseMetrics.rightWristConf,
        rightHipConf: baseMetrics.rightHipConf,
        attemptMinElbow: _counter.attemptMinElbow,
        attemptMaxElbow: _counter.attemptMaxElbow,
      ),
      setupPhase: setupUpdate.phase,
      formCheck: formResult,
      holdProgress: setupUpdate.holdProgress,
      countdownSeconds: setupUpdate.countdownSeconds,
      voiceEvent: setupUpdate.voiceEvent,
    );
  }

  double? _extractBestAlignment(PoseDetectionResult pose) {
    final left = JointAngleCalculator.angleForJoints(
      pose,
      PoseJoint.leftShoulder,
      PoseJoint.leftHip,
      PoseJoint.leftAnkle,
      minConfidence: 0.0,
    );
    final right = JointAngleCalculator.angleForJoints(
      pose,
      PoseJoint.rightShoulder,
      PoseJoint.rightHip,
      PoseJoint.rightAnkle,
      minConfidence: 0.0,
    );
    final leftSide = JointAngleCalculator.hipAngle(
      pose,
      side: BodySide.left,
      minConfidence: 0.0,
    );
    final rightSide = JointAngleCalculator.hipAngle(
      pose,
      side: BodySide.right,
      minConfidence: 0.0,
    );

    if (left != null && right != null) {
      final lConf =
          (pose.landmarks[PoseJoint.leftShoulder]!.likelihood +
              pose.landmarks[PoseJoint.leftHip]!.likelihood +
              pose.landmarks[PoseJoint.leftAnkle]!.likelihood) /
          3.0;
      final rConf =
          (pose.landmarks[PoseJoint.rightShoulder]!.likelihood +
              pose.landmarks[PoseJoint.rightHip]!.likelihood +
              pose.landmarks[PoseJoint.rightAnkle]!.likelihood) /
          3.0;
      return lConf >= rConf ? left : right;
    }
    return left ?? right ?? leftSide ?? rightSide;
  }

  void _logAttempt(PushUpAttemptLog log) {
    final minStr = log.minElbowAngle?.toStringAsFixed(1) ?? '--';
    final maxStr = log.maxElbowAngle?.toStringAsFixed(1) ?? '--';
    final sideStr = _lastActiveSide ?? '--';
    debugPrint(
      '[PushUp] attempt=#${log.attemptNumber} counted=${log.counted} '
      'reason=${log.reason} min=$minStr° max=$maxStr° '
      'dur=${log.duration.inMilliseconds}ms side=$sideStr',
    );
  }
}
