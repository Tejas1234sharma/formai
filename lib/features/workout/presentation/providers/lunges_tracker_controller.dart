import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/lunges_form_check.dart';
import '../../domain/entities/lunges_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/lunges_form_checker.dart';
import '../../domain/usecases/lunges_rep_counter.dart';
import '../../domain/usecases/lunges_setup_flow.dart';
import '../../domain/usecases/pose_posture_helper.dart';

part 'lunges_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [LungesFormChecker],
/// [LungesSetupFlow], [AngleSmoother], and [LungesRepCounter].
@riverpod
class LungesTrackerController extends _$LungesTrackerController {
  static const double _legMinConfidence = PosePostureHelper.liveMinConfidence;

  final LungesFormChecker _formChecker = LungesFormChecker();
  final LungesSetupFlow _setupFlow = LungesSetupFlow();
  final LungesRepCounter _counter = LungesRepCounter(
    confirmationFrames: 2,
    minRepDuration: const Duration(milliseconds: 600),
  );
  final AngleSmoother _smoother = AngleSmoother(alpha: 0.30);

  @override
  LungesSnapshot build() {
    _formChecker.reset();
    _setupFlow.reset();
    _counter.reset();
    _smoother.reset();
    return LungesSnapshot(
      repCount: 0,
      phase: LungesPhase.standing,
      feedback: LungesFeedback.ready,
      isTracking: false,
      setupPhase: LungesSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final formResult = _formChecker.check(pose);
    final setupUpdate = _setupFlow.update(formResult);

    if (pose == null || pose.landmarks.isEmpty) {
      final updated = setupUpdate.phase == LungesSetupPhase.counting
          ? _counter.update(null)
          : _counter.snapshot;
      state = LungesSnapshot(
        repCount: updated.repCount,
        phase: updated.phase,
        feedback: LungesFeedback.noPerson,
        isTracking: false,
        activeSide: updated.activeSide,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    final leg = LungesRepCounter.selectBestLeg(
      pose,
      minConfidence: _legMinConfidence,
    );

    // Do NOT count reps until the 2s form check & 3..2..1..go countdown finish.
    if (setupUpdate.phase != LungesSetupPhase.counting) {
      final setupFeedback = setupUpdate.phase == LungesSetupPhase.readyCountdown
          ? LungesFeedback.ready
          : (formResult.bodyInFrame.passed
                ? LungesFeedback.ready
                : LungesFeedback.notInPosition);
      state = LungesSnapshot(
        repCount: 0,
        phase: LungesPhase.standing,
        feedback: setupFeedback,
        isTracking: leg.angle != null,
        frontKneeAngle: formResult.frontKneeAngle ?? leg.angle,
        activeSide: formResult.frontSide ?? leg.side,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    if (!PosePostureHelper.isSquatPosition(pose)) {
      _smoother.reset();
      final updated = _counter.update(null, isInPosition: false);
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    if (leg.angle == null) {
      final updated = _counter.update(null);
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    final smoothedAngle = _smoother.add(leg.angle);
    final updated = _counter.update(smoothedAngle, activeSide: leg.side);
    state = _withSetup(updated, formResult, setupUpdate);
  }

  /// Resets rep count, state machine, smoothing filter, and setup phase.
  void reset() {
    _formChecker.reset();
    _setupFlow.reset();
    _smoother.reset();
    _counter.reset();
    state = LungesSnapshot(
      repCount: 0,
      phase: LungesPhase.standing,
      feedback: LungesFeedback.ready,
      isTracking: false,
      setupPhase: LungesSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  LungesSnapshot _withSetup(
    LungesSnapshot updated,
    LungesFormCheckResult formResult,
    LungesSetupFlowUpdate setupUpdate,
  ) {
    return LungesSnapshot(
      repCount: updated.repCount,
      phase: updated.phase,
      feedback: updated.feedback,
      isTracking: updated.isTracking,
      frontKneeAngle: updated.frontKneeAngle,
      activeSide: updated.activeSide,
      setupPhase: setupUpdate.phase,
      formCheck: formResult,
      holdProgress: setupUpdate.holdProgress,
      countdownSeconds: setupUpdate.countdownSeconds,
      voiceEvent: setupUpdate.voiceEvent,
    );
  }
}
