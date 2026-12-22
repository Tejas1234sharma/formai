import '../entities/push_up_form_check.dart';

/// Output of a single [PushUpSetupFlow] transition step.
class PushUpSetupFlowUpdate {
  const PushUpSetupFlowUpdate({
    required this.phase,
    required this.holdProgress,
    this.countdownSeconds,
    this.voiceEvent,
  });

  final PushUpSetupPhase phase;

  /// Progress from `0.0` to `1.0` toward the 2-second form hold.
  final double holdProgress;

  /// Active countdown number (`3`, `2`, `1`) during `readyCountdown`.
  final int? countdownSeconds;

  /// One-shot voice coaching trigger emitted on this update, if any.
  final PushUpSetupVoiceEvent? voiceEvent;
}

/// Pure-Dart state machine for the push-up pre-counting setup phase:
/// `checkingForm` -> (2s all checks pass) -> `readyCountdown` (3..2..1..go)
/// -> `counting`.
///
/// During `counting`, monitors severe back sag/pike (`backAngle < 145°` for
/// `> 1s`) and emits [PushUpSetupVoiceEvent.keepBackStraight] once per break
/// without stopping rep counting.
class PushUpSetupFlow {
  PushUpSetupFlow({
    this.holdDuration = const Duration(seconds: 2),
    this.countdownDuration = const Duration(seconds: 3),
    this.badBackThresholdDegrees = 145.0,
    this.badBackRecoveryDegrees = 152.0,
    this.badBackHoldDuration = const Duration(seconds: 1),
  });

  final Duration holdDuration;
  final Duration countdownDuration;
  final double badBackThresholdDegrees;
  final double badBackRecoveryDegrees;
  final Duration badBackHoldDuration;

  PushUpSetupPhase _phase = PushUpSetupPhase.checkingForm;
  DateTime? _allPassedSince;
  DateTime? _countdownStartedAt;
  DateTime? _badBackSince;
  bool _badBackAnnounced = false;

  PushUpSetupPhase get phase => _phase;

  /// Advances the setup state machine using the latest [formResult].
  PushUpSetupFlowUpdate update(
    PushUpFormCheckResult formResult, {
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();

    switch (_phase) {
      case PushUpSetupPhase.checkingForm:
        if (!formResult.allPassed) {
          _allPassedSince = null;
          return const PushUpSetupFlowUpdate(
            phase: PushUpSetupPhase.checkingForm,
            holdProgress: 0.0,
          );
        }

        final started = _allPassedSince ??= timestamp;
        final elapsed = timestamp.difference(started);
        final progress = (elapsed.inMilliseconds / holdDuration.inMilliseconds)
            .clamp(0.0, 1.0);

        if (elapsed >= holdDuration) {
          _phase = PushUpSetupPhase.readyCountdown;
          _allPassedSince = null;
          _countdownStartedAt = timestamp;
          return PushUpSetupFlowUpdate(
            phase: _phase,
            holdProgress: 1.0,
            countdownSeconds: countdownDuration.inSeconds,
            voiceEvent: PushUpSetupVoiceEvent.startCountdown,
          );
        }

        return PushUpSetupFlowUpdate(
          phase: PushUpSetupPhase.checkingForm,
          holdProgress: progress,
        );

      case PushUpSetupPhase.readyCountdown:
        if (!formResult.allPassed) {
          // Form broke during countdown — cancel back to CHECKING_FORM.
          _phase = PushUpSetupPhase.checkingForm;
          _countdownStartedAt = null;
          _allPassedSince = null;
          return const PushUpSetupFlowUpdate(
            phase: PushUpSetupPhase.checkingForm,
            holdProgress: 0.0,
            voiceEvent: PushUpSetupVoiceEvent.cancelCountdown,
          );
        }

        final started = _countdownStartedAt ??= timestamp;
        final elapsed = timestamp.difference(started);
        if (elapsed >= countdownDuration) {
          _phase = PushUpSetupPhase.counting;
          _countdownStartedAt = null;
          _badBackSince = null;
          _badBackAnnounced = false;
          return const PushUpSetupFlowUpdate(
            phase: PushUpSetupPhase.counting,
            holdProgress: 1.0,
          );
        }

        final remainingMs = (countdownDuration - elapsed).inMilliseconds;
        final remainingSec = (remainingMs / 1000.0).ceil().clamp(
          1,
          countdownDuration.inSeconds,
        );
        return PushUpSetupFlowUpdate(
          phase: PushUpSetupPhase.readyCountdown,
          holdProgress: 1.0,
          countdownSeconds: remainingSec,
        );

      case PushUpSetupPhase.counting:
        final backAngle = formResult.backAngle;
        if (backAngle != null && backAngle < badBackThresholdDegrees) {
          final badSince = _badBackSince ??= timestamp;
          if (!_badBackAnnounced &&
              timestamp.difference(badSince) >= badBackHoldDuration) {
            _badBackAnnounced = true;
            return const PushUpSetupFlowUpdate(
              phase: PushUpSetupPhase.counting,
              holdProgress: 1.0,
              voiceEvent: PushUpSetupVoiceEvent.keepBackStraight,
            );
          }
        } else if (backAngle != null && backAngle >= badBackRecoveryDegrees) {
          _badBackSince = null;
          _badBackAnnounced = false;
        } else {
          _badBackSince = null;
        }

        return const PushUpSetupFlowUpdate(
          phase: PushUpSetupPhase.counting,
          holdProgress: 1.0,
        );
    }
  }

  /// Resets the setup phase back to `checkingForm`.
  void reset() {
    _phase = PushUpSetupPhase.checkingForm;
    _allPassedSince = null;
    _countdownStartedAt = null;
    _badBackSince = null;
    _badBackAnnounced = false;
  }
}
