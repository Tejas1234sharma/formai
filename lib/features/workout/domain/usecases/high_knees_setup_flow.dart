import '../entities/high_knees_form_check.dart';

/// Output of a single [HighKneesSetupFlow] transition step.
class HighKneesSetupFlowUpdate {
  const HighKneesSetupFlowUpdate({
    required this.phase,
    required this.holdProgress,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final HighKneesSetupPhase phase;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice coaching trigger emitted on this update, if any.
  final HighKneesSetupVoiceEvent? voiceEvent;
}

/// Pure-Dart state machine for the high knees pre-counting setup phase:
/// `checkingForm` -> (2s all checks pass) -> `readyCountdown` (3..2..1..go)
/// -> `counting`.
class HighKneesSetupFlow {
  HighKneesSetupFlow({
    this.holdDuration = const Duration(seconds: 2),
    this.countdownDuration = const Duration(seconds: 3),
  });

  final Duration holdDuration;
  final Duration countdownDuration;

  HighKneesSetupPhase _phase = HighKneesSetupPhase.checkingForm;
  DateTime? _allPassedSince;
  DateTime? _countdownStartedAt;

  HighKneesSetupPhase get phase => _phase;

  /// Advances the setup state machine using the latest [formResult].
  HighKneesSetupFlowUpdate update(
    HighKneesFormCheckResult formResult, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();

    switch (_phase) {
      case HighKneesSetupPhase.checkingForm:
        if (!formResult.allPassed) {
          _allPassedSince = null;
          return const HighKneesSetupFlowUpdate(
            phase: HighKneesSetupPhase.checkingForm,
            holdProgress: 0.0,
          );
        }

        final started = _allPassedSince ??= timestamp;
        final elapsed = timestamp.difference(started);
        final progress = (elapsed.inMilliseconds / holdDuration.inMilliseconds)
            .clamp(0.0, 1.0);

        if (elapsed >= holdDuration) {
          _phase = HighKneesSetupPhase.readyCountdown;
          _allPassedSince = null;
          _countdownStartedAt = timestamp;
          return HighKneesSetupFlowUpdate(
            phase: _phase,
            holdProgress: 1.0,
            countdownSeconds: countdownDuration.inSeconds,
            voiceEvent: HighKneesSetupVoiceEvent.startCountdown,
          );
        }

        return HighKneesSetupFlowUpdate(
          phase: HighKneesSetupPhase.checkingForm,
          holdProgress: progress,
        );

      case HighKneesSetupPhase.readyCountdown:
        if (!formResult.allPassed) {
          _phase = HighKneesSetupPhase.checkingForm;
          _countdownStartedAt = null;
          _allPassedSince = null;
          return const HighKneesSetupFlowUpdate(
            phase: HighKneesSetupPhase.checkingForm,
            holdProgress: 0.0,
            voiceEvent: HighKneesSetupVoiceEvent.cancelCountdown,
          );
        }

        final started = _countdownStartedAt ??= timestamp;
        final elapsed = timestamp.difference(started);
        if (elapsed >= countdownDuration) {
          _phase = HighKneesSetupPhase.counting;
          _countdownStartedAt = null;
          return const HighKneesSetupFlowUpdate(
            phase: HighKneesSetupPhase.counting,
            holdProgress: 1.0,
          );
        }

        final remainingMs = (countdownDuration - elapsed).inMilliseconds;
        final remainingSec = (remainingMs / 1000.0).ceil().clamp(
          1,
          countdownDuration.inSeconds,
        );
        return HighKneesSetupFlowUpdate(
          phase: HighKneesSetupPhase.readyCountdown,
          holdProgress: 1.0,
          countdownSeconds: remainingSec,
        );

      case HighKneesSetupPhase.counting:
        return const HighKneesSetupFlowUpdate(
          phase: HighKneesSetupPhase.counting,
          holdProgress: 1.0,
        );
    }
  }

  /// Resets the setup phase back to `checkingForm`.
  void reset() {
    _phase = HighKneesSetupPhase.checkingForm;
    _allPassedSince = null;
    _countdownStartedAt = null;
  }
}
