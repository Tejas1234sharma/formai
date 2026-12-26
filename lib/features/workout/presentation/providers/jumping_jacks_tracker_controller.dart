import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/jumping_jacks_form_check.dart';
import '../../domain/entities/jumping_jacks_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/jumping_jacks_form_checker.dart';
import '../../domain/usecases/jumping_jacks_rep_counter.dart';
import '../../domain/usecases/jumping_jacks_setup_flow.dart';
import '../../domain/usecases/pose_posture_helper.dart';

part 'jumping_jacks_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [JumpingJacksFormChecker],
/// [JumpingJacksSetupFlow], [AdaptiveAngleSmoother], and
/// [JumpingJacksRepCounter].
@riverpod
class JumpingJacksTrackerController extends _$JumpingJacksTrackerController {
  static const double _minConfidence = PosePostureHelper.liveMinConfidence;

  final JumpingJacksFormChecker _formChecker = JumpingJacksFormChecker();
  final JumpingJacksSetupFlow _setupFlow = JumpingJacksSetupFlow();
  final JumpingJacksRepCounter _counter = JumpingJacksRepCounter(
    confirmationFrames: 2,
    minRepDuration: const Duration(milliseconds: 350),
  );

  // Adaptive smoother tuned for fast ankle-spread ratio changes (0.6x -> 1.8x)
  // so rapid 1 rep/sec jumping jacks do not lag or miss peaks.
  final AdaptiveAngleSmoother _spreadSmoother = AdaptiveAngleSmoother(
    minAlpha: 0.45,
    maxAlpha: 0.90,
    lowDeltaDegrees: 0.08,
    highDeltaDegrees: 0.35,
  );

  @override
  JumpingJacksSnapshot build() {
    _setupFlow.reset();
    _counter.reset();
    _spreadSmoother.reset();
    return JumpingJacksSnapshot(
      repCount: 0,
      phase: JumpingJacksPhase.closed,
      feedback: JumpingJacksFeedback.ready,
      isTracking: false,
      setupPhase: JumpingJacksSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final formResult = _formChecker.check(pose);
    final setupUpdate = _setupFlow.update(formResult);

    if (pose == null || pose.landmarks.isEmpty) {
      final updated = setupUpdate.phase == JumpingJacksSetupPhase.counting
          ? _counter.updateFromSignals(null)
          : _counter.snapshot;
      state = JumpingJacksSnapshot(
        repCount: updated.repCount,
        phase: updated.phase,
        feedback: JumpingJacksFeedback.noPerson,
        isTracking: false,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    final signals = JumpingJacksRepCounter.extractSignals(
      pose,
      minConfidence: _minConfidence,
    );

    // Do NOT count reps until the 2s form check & 3..2..1..go countdown finish.
    if (setupUpdate.phase != JumpingJacksSetupPhase.counting) {
      final setupFeedback =
          setupUpdate.phase == JumpingJacksSetupPhase.readyCountdown
          ? JumpingJacksFeedback.ready
          : (formResult.bodyInFrame.passed
                ? JumpingJacksFeedback.ready
                : JumpingJacksFeedback.notInPosition);
      state = JumpingJacksSnapshot(
        repCount: 0,
        phase: JumpingJacksPhase.closed,
        feedback: setupFeedback,
        isTracking: signals != null,
        ankleSpreadRatio: signals?.ankleSpreadRatio,
        armsUp: signals?.armsOpen,
        legsWide: signals != null
            ? signals.ankleSpreadRatio > _counter.openAnkleRatio
            : null,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    if (signals == null) {
      final updated = _counter.updateFromSignals(null);
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    final smoothedSpread =
        _spreadSmoother.add(signals.ankleSpreadRatio) ??
        signals.ankleSpreadRatio;
    final updated = _counter.update(
      armsOpen: signals.armsOpen,
      armsClosed: signals.armsClosed,
      ankleSpreadRatio: smoothedSpread,
    );
    state = _withSetup(updated, formResult, setupUpdate);
  }

  /// Resets rep count, state machine, smoothing filter, and setup phase.
  void reset() {
    _setupFlow.reset();
    _spreadSmoother.reset();
    _counter.reset();
    state = JumpingJacksSnapshot(
      repCount: 0,
      phase: JumpingJacksPhase.closed,
      feedback: JumpingJacksFeedback.ready,
      isTracking: false,
      setupPhase: JumpingJacksSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  JumpingJacksSnapshot _withSetup(
    JumpingJacksSnapshot updated,
    JumpingJacksFormCheckResult formResult,
    JumpingJacksSetupFlowUpdate setupUpdate,
  ) {
    return JumpingJacksSnapshot(
      repCount: updated.repCount,
      phase: updated.phase,
      feedback: updated.feedback,
      isTracking: updated.isTracking,
      ankleSpreadRatio: updated.ankleSpreadRatio,
      armsUp: updated.armsUp,
      legsWide: updated.legsWide,
      setupPhase: setupUpdate.phase,
      formCheck: formResult,
      holdProgress: setupUpdate.holdProgress,
      countdownSeconds: setupUpdate.countdownSeconds,
      voiceEvent: setupUpdate.voiceEvent,
    );
  }
}
