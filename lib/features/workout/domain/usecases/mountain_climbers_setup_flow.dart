import '../entities/mountain_climbers_form_check.dart';

/// Output of a single [MountainClimbersSetupFlow] transition step.
class MountainClimbersSetupFlowUpdate {
  const MountainClimbersSetupFlowUpdate({
    required this.phase,
    required this.holdProgress,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final MountainClimbersSetupPhase phase;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice coaching trigger emitted on this update, if any.
  final MountainClimbersSetupVoiceEvent? voiceEvent;
}

/// Pure-Dart state machine for the mountain climbers pre-counting setup phase:
/// `checkingForm` -> (2s all checks pass) -> `readyCountdown` (3..2..1..go)
/// -> `counting`.
class MountainClimbersSetupFlow {
  MountainClimbersSetupFlow({
    this.holdDuration = const Duration(seconds: 2),
    this.countdownDuration = const Duration(seconds: 3),
  });

  final Duration holdDuration;
  final Duration countdownDuration;

  MountainClimbersSetupPhase _phase = MountainClimbersSetupPhase.checkingForm;
  DateTime? _allPassedSince;
  DateTime? _countdownStartedAt;

  MountainClimbersSetupPhase get phase => _phase;

  /// Advances the setup state machine using the latest [formResult].
  MountainClimbersSetupFlowUpdate update(
    MountainClimbersFormCheckResult formResult, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();

    switch (_phase) {
      case MountainClimbersSetupPhase.checkingForm:
        if (!formResult.allPassed) {
          _allPassedSince = null;
          return const MountainClimbersSetupFlowUpdate(
            phase: MountainClimbersSetupPhase.checkingForm,
            holdProgress: 0.0,
          );
        }

        final started = _allPassedSince ??= timestamp;
        final elapsed = timestamp.difference(started);
        final progress = (elapsed.inMilliseconds / holdDuration.inMilliseconds)
            .clamp(0.0, 1.0);

        if (elapsed >= holdDuration) {
          _phase = MountainClimbersSetupPhase.readyCountdown;
          _allPassedSince = null;
          _countdownStartedAt = timestamp;
          return MountainClimbersSetupFlowUpdate(
            phase: _phase,
            holdProgress: 1.0,
            countdownSeconds: countdownDuration.inSeconds,
            voiceEvent: MountainClimbersSetupVoiceEvent.startCountdown,
          );
        }

        return MountainClimbersSetupFlowUpdate(
          phase: MountainClimbersSetupPhase.checkingForm,
          holdProgress: progress,
        );

      case MountainClimbersSetupPhase.readyCountdown:
        if (!formResult.allPassed) {
          _phase = MountainClimbersSetupPhase.checkingForm;
          _countdownStartedAt = null;
          _allPassedSince = null;
          return const MountainClimbersSetupFlowUpdate(
            phase: MountainClimbersSetupPhase.checkingForm,
            holdProgress: 0.0,
            voiceEvent: MountainClimbersSetupVoiceEvent.cancelCountdown,
          );
        }

        final started = _countdownStartedAt ??= timestamp;
        final elapsed = timestamp.difference(started);
        if (elapsed >= countdownDuration) {
          _phase = MountainClimbersSetupPhase.counting;
          _countdownStartedAt = null;
          return const MountainClimbersSetupFlowUpdate(
            phase: MountainClimbersSetupPhase.counting,
            holdProgress: 1.0,
          );
        }

        final remainingMs = (countdownDuration - elapsed).inMilliseconds;
        final remainingSec = (remainingMs / 1000.0).ceil().clamp(
          1,
          countdownDuration.inSeconds,
        );
        return MountainClimbersSetupFlowUpdate(
          phase: MountainClimbersSetupPhase.readyCountdown,
          holdProgress: 1.0,
          countdownSeconds: remainingSec,
        );

      case MountainClimbersSetupPhase.counting:
        return const MountainClimbersSetupFlowUpdate(
          phase: MountainClimbersSetupPhase.counting,
          holdProgress: 1.0,
        );
    }
  }

  /// Resets the setup phase back to `checkingForm`.
  void reset() {
    _phase = MountainClimbersSetupPhase.checkingForm;
    _allPassedSince = null;
    _countdownStartedAt = null;
  }
}
