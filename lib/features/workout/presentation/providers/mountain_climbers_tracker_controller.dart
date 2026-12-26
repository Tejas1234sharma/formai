import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/mountain_climbers_form_check.dart';
import '../../domain/entities/mountain_climbers_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/mountain_climbers_form_checker.dart';
import '../../domain/usecases/mountain_climbers_rep_counter.dart';
import '../../domain/usecases/mountain_climbers_setup_flow.dart';
import '../../domain/usecases/pose_posture_helper.dart';

part 'mountain_climbers_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [MountainClimbersFormChecker],
/// [MountainClimbersSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [MountainClimbersRepCounter].
@riverpod
class MountainClimbersTrackerController
    extends _$MountainClimbersTrackerController {
  static const double _minConfidence = PosePostureHelper.liveMinConfidence;

  final MountainClimbersFormChecker _formChecker =
      MountainClimbersFormChecker();
  final MountainClimbersSetupFlow _setupFlow = MountainClimbersSetupFlow();
  final MountainClimbersRepCounter _counter = MountainClimbersRepCounter(
    confirmationFrames: 2,
    minDriveInterval: const Duration(milliseconds: 200),
  );

  // Responsive smoothing so fast 2 drives/sec tucks stay clean without lag.
  final AdaptiveAngleSmoother _leftSmoother = AdaptiveAngleSmoother(
    minAlpha: 0.45,
    maxAlpha: 0.90,
    lowDeltaDegrees: 8.0,
    highDeltaDegrees: 28.0,
  );
  final AdaptiveAngleSmoother _rightSmoother = AdaptiveAngleSmoother(
    minAlpha: 0.45,
    maxAlpha: 0.90,
    lowDeltaDegrees: 8.0,
    highDeltaDegrees: 28.0,
  );

  @override
  MountainClimbersSnapshot build() {
    _formChecker.reset();
    _setupFlow.reset();
    _counter.reset();
    _leftSmoother.reset();
    _rightSmoother.reset();
    return MountainClimbersSnapshot(
      repCount: 0,
      leftPhase: MountainClimbersLegPhase.extended,
      rightPhase: MountainClimbersLegPhase.extended,
      feedback: MountainClimbersFeedback.ready,
      isTracking: false,
      setupPhase: MountainClimbersSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final formResult = _formChecker.check(pose);
    final setupUpdate = _setupFlow.update(formResult);

    if (pose == null || pose.landmarks.isEmpty) {
      final updated = setupUpdate.phase == MountainClimbersSetupPhase.counting
          ? _counter.update(leftKneeAngle: null, rightKneeAngle: null)
          : _counter.snapshot;
      state = MountainClimbersSnapshot(
        repCount: updated.repCount,
        leftPhase: updated.leftPhase,
        rightPhase: updated.rightPhase,
        lastLeg: updated.lastLeg,
        feedback: MountainClimbersFeedback.noPerson,
        isTracking: false,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    final signals = MountainClimbersRepCounter.extractSignals(
      pose,
      minConfidence: _minConfidence,
    );

    // Do NOT count reps until the 2s form check & 3..2..1..go countdown finish.
    if (setupUpdate.phase != MountainClimbersSetupPhase.counting) {
      final setupFeedback =
          setupUpdate.phase == MountainClimbersSetupPhase.readyCountdown
          ? MountainClimbersFeedback.ready
          : (formResult.bodyInFrame.passed
                ? MountainClimbersFeedback.ready
                : MountainClimbersFeedback.notInPosition);
      state = MountainClimbersSnapshot(
        repCount: 0,
        leftPhase: MountainClimbersLegPhase.extended,
        rightPhase: MountainClimbersLegPhase.extended,
        feedback: setupFeedback,
        isTracking: signals != null,
        leftKneeAngle: signals?.leftKneeAngle,
        rightKneeAngle: signals?.rightKneeAngle,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    // Track horizontal plank body inside the portrait frame (never rotate UI).
    if (!PosePostureHelper.isPushUpPosition(pose)) {
      _leftSmoother.reset();
      _rightSmoother.reset();
      final updated = _counter.update(
        leftKneeAngle: null,
        rightKneeAngle: null,
        isInPosition: false,
      );
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    if (signals == null) {
      final updated = _counter.update(
        leftKneeAngle: null,
        rightKneeAngle: null,
      );
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    final smoothedLeft = _leftSmoother.add(signals.leftKneeAngle);
    final smoothedRight = _rightSmoother.add(signals.rightKneeAngle);
    final updated = _counter.update(
      leftKneeAngle: smoothedLeft,
      rightKneeAngle: smoothedRight,
    );
    state = _withSetup(updated, formResult, setupUpdate);
  }

  /// Resets total count, state machines, smoothers, and setup phase.
  void reset() {
    _formChecker.reset();
    _setupFlow.reset();
    _leftSmoother.reset();
    _rightSmoother.reset();
    _counter.reset();
    state = MountainClimbersSnapshot(
      repCount: 0,
      leftPhase: MountainClimbersLegPhase.extended,
      rightPhase: MountainClimbersLegPhase.extended,
      feedback: MountainClimbersFeedback.ready,
      isTracking: false,
      setupPhase: MountainClimbersSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  MountainClimbersSnapshot _withSetup(
    MountainClimbersSnapshot updated,
    MountainClimbersFormCheckResult formResult,
    MountainClimbersSetupFlowUpdate setupUpdate,
  ) {
    return MountainClimbersSnapshot(
      repCount: updated.repCount,
      leftPhase: updated.leftPhase,
      rightPhase: updated.rightPhase,
      lastLeg: updated.lastLeg,
      feedback: updated.feedback,
      isTracking: updated.isTracking,
      leftKneeAngle: updated.leftKneeAngle,
      rightKneeAngle: updated.rightKneeAngle,
      setupPhase: setupUpdate.phase,
      formCheck: formResult,
      holdProgress: setupUpdate.holdProgress,
      countdownSeconds: setupUpdate.countdownSeconds,
      voiceEvent: setupUpdate.voiceEvent,
    );
  }
}
