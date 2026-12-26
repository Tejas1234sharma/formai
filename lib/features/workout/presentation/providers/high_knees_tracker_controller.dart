import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/high_knees_form_check.dart';
import '../../domain/entities/high_knees_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/high_knees_form_checker.dart';
import '../../domain/usecases/high_knees_rep_counter.dart';
import '../../domain/usecases/high_knees_setup_flow.dart';
import '../../domain/usecases/pose_posture_helper.dart';

part 'high_knees_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [HighKneesFormChecker],
/// [HighKneesSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [HighKneesRepCounter].
@riverpod
class HighKneesTrackerController extends _$HighKneesTrackerController {
  static const double _minConfidence = PosePostureHelper.liveMinConfidence;

  final HighKneesFormChecker _formChecker = HighKneesFormChecker();
  final HighKneesSetupFlow _setupFlow = HighKneesSetupFlow();
  final HighKneesRepCounter _counter = HighKneesRepCounter(
    confirmationFrames: 2,
    minStepInterval: const Duration(milliseconds: 200),
  );

  // Responsive smoothing so fast 2 steps/sec raises stay smooth without lag.
  final AdaptiveAngleSmoother _leftSmoother = AdaptiveAngleSmoother(
    minAlpha: 0.45,
    maxAlpha: 0.90,
    lowDeltaDegrees: 0.05,
    highDeltaDegrees: 0.25,
  );
  final AdaptiveAngleSmoother _rightSmoother = AdaptiveAngleSmoother(
    minAlpha: 0.45,
    maxAlpha: 0.90,
    lowDeltaDegrees: 0.05,
    highDeltaDegrees: 0.25,
  );

  @override
  HighKneesSnapshot build() {
    _setupFlow.reset();
    _counter.reset();
    _leftSmoother.reset();
    _rightSmoother.reset();
    return HighKneesSnapshot(
      repCount: 0,
      leftPhase: HighKneesLegPhase.down,
      rightPhase: HighKneesLegPhase.down,
      feedback: HighKneesFeedback.ready,
      isTracking: false,
      setupPhase: HighKneesSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final formResult = _formChecker.check(pose);
    final setupUpdate = _setupFlow.update(formResult);

    if (pose == null || pose.landmarks.isEmpty) {
      final updated = setupUpdate.phase == HighKneesSetupPhase.counting
          ? _counter.update(leftLiftRatio: null, rightLiftRatio: null)
          : _counter.snapshot;
      state = HighKneesSnapshot(
        repCount: updated.repCount,
        leftPhase: updated.leftPhase,
        rightPhase: updated.rightPhase,
        lastLeg: updated.lastLeg,
        feedback: HighKneesFeedback.noPerson,
        isTracking: false,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    final signals = HighKneesRepCounter.extractSignals(
      pose,
      minConfidence: _minConfidence,
    );

    // Do NOT count reps until the 2s form check & 3..2..1..go countdown finish.
    if (setupUpdate.phase != HighKneesSetupPhase.counting) {
      final setupFeedback =
          setupUpdate.phase == HighKneesSetupPhase.readyCountdown
          ? HighKneesFeedback.ready
          : (formResult.bodyInFrame.passed
                ? HighKneesFeedback.ready
                : HighKneesFeedback.notInPosition);
      state = HighKneesSnapshot(
        repCount: 0,
        leftPhase: HighKneesLegPhase.down,
        rightPhase: HighKneesLegPhase.down,
        feedback: setupFeedback,
        isTracking: signals != null,
        leftLiftRatio: signals?.leftLiftRatio,
        rightLiftRatio: signals?.rightLiftRatio,
        setupPhase: setupUpdate.phase,
        formCheck: formResult,
        holdProgress: setupUpdate.holdProgress,
        countdownSeconds: setupUpdate.countdownSeconds,
        voiceEvent: setupUpdate.voiceEvent,
      );
      return;
    }

    if (signals == null) {
      final updated = _counter.update(
        leftLiftRatio: null,
        rightLiftRatio: null,
      );
      state = _withSetup(updated, formResult, setupUpdate);
      return;
    }

    final smoothedLeft = _leftSmoother.add(signals.leftLiftRatio);
    final smoothedRight = _rightSmoother.add(signals.rightLiftRatio);
    final updated = _counter.update(
      leftLiftRatio: smoothedLeft,
      rightLiftRatio: smoothedRight,
    );
    state = _withSetup(updated, formResult, setupUpdate);
  }

  /// Resets total count, state machines, smoothers, and setup phase.
  void reset() {
    _setupFlow.reset();
    _leftSmoother.reset();
    _rightSmoother.reset();
    _counter.reset();
    state = HighKneesSnapshot(
      repCount: 0,
      leftPhase: HighKneesLegPhase.down,
      rightPhase: HighKneesLegPhase.down,
      feedback: HighKneesFeedback.ready,
      isTracking: false,
      setupPhase: HighKneesSetupPhase.checkingForm,
      formCheck: _formChecker.check(null),
    );
  }

  HighKneesSnapshot _withSetup(
    HighKneesSnapshot updated,
    HighKneesFormCheckResult formResult,
    HighKneesSetupFlowUpdate setupUpdate,
  ) {
    return HighKneesSnapshot(
      repCount: updated.repCount,
      leftPhase: updated.leftPhase,
      rightPhase: updated.rightPhase,
      lastLeg: updated.lastLeg,
      feedback: updated.feedback,
      isTracking: updated.isTracking,
      leftLiftRatio: updated.leftLiftRatio,
      rightLiftRatio: updated.rightLiftRatio,
      setupPhase: setupUpdate.phase,
      formCheck: formResult,
      holdProgress: setupUpdate.holdProgress,
      countdownSeconds: setupUpdate.countdownSeconds,
      voiceEvent: setupUpdate.voiceEvent,
    );
  }
}
