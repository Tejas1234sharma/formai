import '../entities/jumping_jacks_form_check.dart';

/// Output of a single [JumpingJacksSetupFlow] transition step.
class JumpingJacksSetupFlowUpdate {
  const JumpingJacksSetupFlowUpdate({
    required this.phase,
    required this.holdProgress,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final JumpingJacksSetupPhase phase;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice coaching trigger emitted on this update, if any.
  final JumpingJacksSetupVoiceEvent? voiceEvent;
}

/// Pure-Dart state machine for the jumping jacks pre-counting setup phase:
/// `checkingForm` -> (2s all checks pass) -> `readyCountdown` (3..2..1..go)
/// -> `counting`.
///
/// Any form break during the hold resets progress; any break during countdown
/// cancels back to `checkingForm` and emits
/// [JumpingJacksSetupVoiceEvent.cancelCountdown].
class JumpingJacksSetupFlow {
  JumpingJacksSetupFlow({
    this.holdDuration = const Duration(seconds: 2),
    this.countdownDuration = const Duration(seconds: 3),
  });

  final Duration holdDuration;
  final Duration countdownDuration;

  JumpingJacksSetupPhase _phase = JumpingJacksSetupPhase.checkingForm;
  DateTime? _allPassedSince;
  DateTime? _countdownStartedAt;

  JumpingJacksSetupPhase get phase => _phase;

  /// Advances the setup state machine using the latest [formResult].
  JumpingJacksSetupFlowUpdate update(
    JumpingJacksFormCheckResult formResult, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();

    switch (_phase) {
      case JumpingJacksSetupPhase.checkingForm:
        if (!formResult.allPassed) {
          _allPassedSince = null;
          return const JumpingJacksSetupFlowUpdate(
            phase: JumpingJacksSetupPhase.checkingForm,
            holdProgress: 0.0,
          );
        }

        final started = _allPassedSince ??= timestamp;
        final elapsed = timestamp.difference(started);
        final progress = (elapsed.inMilliseconds / holdDuration.inMilliseconds)
            .clamp(0.0, 1.0);

        if (elapsed >= holdDuration) {
          _phase = JumpingJacksSetupPhase.readyCountdown;
          _allPassedSince = null;
          _countdownStartedAt = timestamp;
          return JumpingJacksSetupFlowUpdate(
            phase: _phase,
            holdProgress: 1.0,
            countdownSeconds: countdownDuration.inSeconds,
            voiceEvent: JumpingJacksSetupVoiceEvent.startCountdown,
          );
        }

        return JumpingJacksSetupFlowUpdate(
          phase: JumpingJacksSetupPhase.checkingForm,
          holdProgress: progress,
        );

      case JumpingJacksSetupPhase.readyCountdown:
        if (!formResult.allPassed) {
          _phase = JumpingJacksSetupPhase.checkingForm;
          _countdownStartedAt = null;
          _allPassedSince = null;
          return const JumpingJacksSetupFlowUpdate(
            phase: JumpingJacksSetupPhase.checkingForm,
            holdProgress: 0.0,
            voiceEvent: JumpingJacksSetupVoiceEvent.cancelCountdown,
          );
        }

        final started = _countdownStartedAt ??= timestamp;
        final elapsed = timestamp.difference(started);
        if (elapsed >= countdownDuration) {
          _phase = JumpingJacksSetupPhase.counting;
          _countdownStartedAt = null;
          return const JumpingJacksSetupFlowUpdate(
            phase: JumpingJacksSetupPhase.counting,
            holdProgress: 1.0,
          );
        }

        final remainingMs = (countdownDuration - elapsed).inMilliseconds;
        final remainingSec = (remainingMs / 1000.0).ceil().clamp(
          1,
          countdownDuration.inSeconds,
        );
        return JumpingJacksSetupFlowUpdate(
          phase: JumpingJacksSetupPhase.readyCountdown,
          holdProgress: 1.0,
          countdownSeconds: remainingSec,
        );

      case JumpingJacksSetupPhase.counting:
        return const JumpingJacksSetupFlowUpdate(
          phase: JumpingJacksSetupPhase.counting,
          holdProgress: 1.0,
        );
    }
  }

  /// Resets the setup phase back to `checkingForm`.
  void reset() {
    _phase = JumpingJacksSetupPhase.checkingForm;
    _allPassedSince = null;
    _countdownStartedAt = null;
  }
}
