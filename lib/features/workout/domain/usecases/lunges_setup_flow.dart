import '../entities/lunges_form_check.dart';

/// Output of a single [LungesSetupFlow] transition step.
class LungesSetupFlowUpdate {
  const LungesSetupFlowUpdate({
    required this.phase,
    required this.holdProgress,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final LungesSetupPhase phase;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice coaching trigger emitted on this update, if any.
  final LungesSetupVoiceEvent? voiceEvent;
}

/// Pure-Dart state machine for the lunges pre-counting setup phase:
/// `checkingForm` -> (2s all checks pass) -> `readyCountdown` (3..2..1..go)
/// -> `counting`.
///
/// Any form break during the 2-second hold resets hold progress. Any form
/// break during the countdown cancels back to `checkingForm` and emits
/// [LungesSetupVoiceEvent.cancelCountdown].
class LungesSetupFlow {
  LungesSetupFlow({
    this.holdDuration = const Duration(seconds: 2),
    this.countdownDuration = const Duration(seconds: 3),
  });

  final Duration holdDuration;
  final Duration countdownDuration;

  LungesSetupPhase _phase = LungesSetupPhase.checkingForm;
  DateTime? _allPassedSince;
  DateTime? _countdownStartedAt;

  LungesSetupPhase get phase => _phase;

  /// Advances the setup state machine using the latest [formResult].
  LungesSetupFlowUpdate update(
    LungesFormCheckResult formResult, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();

    switch (_phase) {
      case LungesSetupPhase.checkingForm:
        if (!formResult.allPassed) {
          _allPassedSince = null;
          return const LungesSetupFlowUpdate(
            phase: LungesSetupPhase.checkingForm,
            holdProgress: 0.0,
          );
        }

        final started = _allPassedSince ??= timestamp;
        final elapsed = timestamp.difference(started);
        final progress = (elapsed.inMilliseconds / holdDuration.inMilliseconds)
            .clamp(0.0, 1.0);

        if (elapsed >= holdDuration) {
          _phase = LungesSetupPhase.readyCountdown;
          _allPassedSince = null;
          _countdownStartedAt = timestamp;
          return LungesSetupFlowUpdate(
            phase: _phase,
            holdProgress: 1.0,
            countdownSeconds: countdownDuration.inSeconds,
            voiceEvent: LungesSetupVoiceEvent.startCountdown,
          );
        }

        return LungesSetupFlowUpdate(
          phase: LungesSetupPhase.checkingForm,
          holdProgress: progress,
        );

      case LungesSetupPhase.readyCountdown:
        if (!formResult.allPassed) {
          // Form broke during countdown — cancel back to CHECKING_FORM.
          _phase = LungesSetupPhase.checkingForm;
          _countdownStartedAt = null;
          _allPassedSince = null;
          return const LungesSetupFlowUpdate(
            phase: LungesSetupPhase.checkingForm,
            holdProgress: 0.0,
            voiceEvent: LungesSetupVoiceEvent.cancelCountdown,
          );
        }

        final started = _countdownStartedAt ??= timestamp;
        final elapsed = timestamp.difference(started);
        if (elapsed >= countdownDuration) {
          _phase = LungesSetupPhase.counting;
          _countdownStartedAt = null;
          return const LungesSetupFlowUpdate(
            phase: LungesSetupPhase.counting,
            holdProgress: 1.0,
          );
        }

        final remainingMs = (countdownDuration - elapsed).inMilliseconds;
        final remainingSec = (remainingMs / 1000.0).ceil().clamp(
          1,
          countdownDuration.inSeconds,
        );
        return LungesSetupFlowUpdate(
          phase: LungesSetupPhase.readyCountdown,
          holdProgress: 1.0,
          countdownSeconds: remainingSec,
        );

      case LungesSetupPhase.counting:
        return const LungesSetupFlowUpdate(
          phase: LungesSetupPhase.counting,
          holdProgress: 1.0,
        );
    }
  }

  /// Resets the setup phase back to `checkingForm`.
  void reset() {
    _phase = LungesSetupPhase.checkingForm;
    _allPassedSince = null;
    _countdownStartedAt = null;
  }
}
