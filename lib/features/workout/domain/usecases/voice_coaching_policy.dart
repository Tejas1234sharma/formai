import '../entities/high_knees_form_check.dart';
import '../entities/high_knees_state.dart';
import '../entities/jumping_jacks_form_check.dart';
import '../entities/jumping_jacks_state.dart';
import '../entities/lunges_form_check.dart';
import '../entities/lunges_state.dart';
import '../entities/mountain_climbers_form_check.dart';
import '../entities/mountain_climbers_state.dart';
import '../entities/plank_state.dart';
import '../entities/push_up_form_check.dart';
import '../entities/push_up_state.dart';
import '../entities/squat_state.dart';
import '../entities/workout_exercise.dart';
import '../repositories/voice_coach.dart';

/// Pure-Dart voice coaching policy enforcing anti-spam speaking rules:
/// - Rep increments speak only the number (`"One"`, `"Two"`, …) and interrupt
///   any active cue.
/// - Form cues speak only when entering a cue state, with a per-cue cooldown
///   of at least [cueCooldown] (`4s`).
/// - `"Step into frame"` speaks at most once every [noPersonCooldown] (`10s`).
/// - Plank announces every `10s` of accumulated good-form time and never
///   announces resume.
/// - Muting immediately stops speech and silences all events.
class VoiceCoachingPolicy {
  VoiceCoachingPolicy({
    required this.coach,
    this.cueCooldown = const Duration(seconds: 4),
    this.noPersonCooldown = const Duration(seconds: 10),
    this.plankMilestoneSeconds = 10,
    this._isMuted = false,
  });

  final VoiceCoach coach;
  final Duration cueCooldown;
  final Duration noPersonCooldown;
  final int plankMilestoneSeconds;

  bool _isMuted;
  int _lastSquatReps = 0;
  int _lastPushUpReps = 0;
  int _lastLungesReps = 0;
  int _lastJumpingJacksReps = 0;
  int _lastHighKneesReps = 0;
  int _lastMountainClimbersReps = 0;
  int _lastPlankMilestone = 0;

  String? _lastCue;
  final Map<String, DateTime> _lastSpokenAt = {};

  bool get isMuted => _isMuted;

  /// Updates mute state; muting stops speech immediately.
  Future<void> setMuted(bool muted) async {
    _isMuted = muted;
    if (muted) {
      await coach.stop();
    }
  }

  /// Processes a new squat tracker snapshot.
  Future<void> handleSquat(SquatSnapshot snapshot, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.repCount < _lastSquatReps) {
      _lastSquatReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastSquatReps) {
      _lastSquatReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      SquatFeedback.goDeeper => 'Go deeper',
      SquatFeedback.notInPosition => 'Stand in full view',
      SquatFeedback.noPerson => 'Step into frame',
      SquatFeedback.ready ||
      SquatFeedback.goodDepth ||
      SquatFeedback.repCounted => null,
    };

    final cooldown = snapshot.feedback == SquatFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new push-up tracker snapshot.
  Future<void> handlePushUp(PushUpSnapshot snapshot, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.voiceEvent == PushUpSetupVoiceEvent.startCountdown) {
      _lastCue = null;
      await _speakImmediate('Perfect form. Starting in 3, 2, 1, go');
      return;
    }
    if (snapshot.voiceEvent == PushUpSetupVoiceEvent.cancelCountdown) {
      _lastCue = null;
      await coach.stop();
      return;
    }
    if (snapshot.voiceEvent == PushUpSetupVoiceEvent.keepBackStraight) {
      _lastCue = null;
      await _speakImmediate('Keep your back straight');
      return;
    }

    if (snapshot.setupPhase == PushUpSetupPhase.readyCountdown) {
      return;
    }

    if (snapshot.setupPhase == PushUpSetupPhase.checkingForm) {
      final setupCue = snapshot.formCheck?.firstFailingCue;
      final isNoPerson = setupCue == 'Step into frame';
      await _handleCue(
        setupCue,
        cooldown: isNoPerson ? noPersonCooldown : cueCooldown,
        now: timestamp,
      );
      return;
    }

    if (snapshot.repCount < _lastPushUpReps) {
      _lastPushUpReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastPushUpReps) {
      _lastPushUpReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      PushUpFeedback.goLower => 'Go lower',
      PushUpFeedback.notInPosition => 'Get into push-up position',
      PushUpFeedback.lowConfidence => 'Move closer',
      PushUpFeedback.noPerson => 'Step into frame',
      PushUpFeedback.ready ||
      PushUpFeedback.goodDepth ||
      PushUpFeedback.repCounted => null,
    };

    final cooldown =
        snapshot.feedback == PushUpFeedback.noPerson ||
            snapshot.feedback == PushUpFeedback.lowConfidence
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new plank tracker snapshot.
  Future<void> handlePlank(PlankSnapshot snapshot, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();

    final currentMilestone =
        (snapshot.elapsed.inSeconds ~/ plankMilestoneSeconds) *
        plankMilestoneSeconds;
    if (snapshot.elapsed == Duration.zero) {
      _lastPlankMilestone = 0;
    } else if (snapshot.isRunning &&
        currentMilestone >= plankMilestoneSeconds &&
        currentMilestone > _lastPlankMilestone) {
      _lastPlankMilestone = currentMilestone;
      _lastCue = null;
      await _speakImmediate('$currentMilestone seconds');
      return;
    }

    // Do NOT announce resume (goodForm) or ready.
    final cue = switch (snapshot.feedback) {
      PlankFeedback.hipsTooHigh => 'Hips too high',
      PlankFeedback.hipsTooLow => 'Hips too low',
      PlankFeedback.notInPosition => 'Get into plank position',
      PlankFeedback.noPerson => 'Step into frame',
      PlankFeedback.ready || PlankFeedback.goodForm => null,
    };

    final cooldown = snapshot.feedback == PlankFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new lunges tracker snapshot.
  Future<void> handleLunges(LungesSnapshot snapshot, {DateTime? now}) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.voiceEvent == LungesSetupVoiceEvent.startCountdown) {
      _lastCue = null;
      await _speakImmediate('Perfect form. Starting in 3, 2, 1, go');
      return;
    }
    if (snapshot.voiceEvent == LungesSetupVoiceEvent.cancelCountdown) {
      _lastCue = null;
      await coach.stop();
      return;
    }

    if (snapshot.setupPhase == LungesSetupPhase.readyCountdown) {
      return;
    }

    if (snapshot.setupPhase == LungesSetupPhase.checkingForm) {
      final setupCue = snapshot.formCheck?.firstFailingCue;
      final isNoPerson = setupCue == 'Step into frame';
      await _handleCue(
        setupCue,
        cooldown: isNoPerson ? noPersonCooldown : cueCooldown,
        now: timestamp,
      );
      return;
    }

    if (snapshot.repCount < _lastLungesReps) {
      _lastLungesReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastLungesReps) {
      _lastLungesReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      LungesFeedback.goDeeper => 'Go deeper',
      LungesFeedback.notInPosition => 'Stand in full view',
      LungesFeedback.noPerson => 'Step into frame',
      LungesFeedback.ready ||
      LungesFeedback.goodDepth ||
      LungesFeedback.repCounted => null,
    };

    final cooldown = snapshot.feedback == LungesFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new jumping jacks tracker snapshot.
  Future<void> handleJumpingJacks(
    JumpingJacksSnapshot snapshot, {
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.voiceEvent == JumpingJacksSetupVoiceEvent.startCountdown) {
      _lastCue = null;
      await _speakImmediate('Perfect form. Starting in 3, 2, 1, go');
      return;
    }
    if (snapshot.voiceEvent == JumpingJacksSetupVoiceEvent.cancelCountdown) {
      _lastCue = null;
      await coach.stop();
      return;
    }

    if (snapshot.setupPhase == JumpingJacksSetupPhase.readyCountdown) {
      return;
    }

    if (snapshot.setupPhase == JumpingJacksSetupPhase.checkingForm) {
      final setupCue = snapshot.formCheck?.firstFailingCue;
      final isNoPerson =
          setupCue == 'Step into frame' ||
          setupCue == 'Step back so full body shows';
      await _handleCue(
        setupCue,
        cooldown: isNoPerson ? noPersonCooldown : cueCooldown,
        now: timestamp,
      );
      return;
    }

    if (snapshot.repCount < _lastJumpingJacksReps) {
      _lastJumpingJacksReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastJumpingJacksReps) {
      _lastJumpingJacksReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      JumpingJacksFeedback.armsUpLegsOut => 'Arms up, legs out together',
      JumpingJacksFeedback.notInPosition => 'Stand facing camera',
      JumpingJacksFeedback.noPerson => 'Step into frame',
      JumpingJacksFeedback.ready ||
      JumpingJacksFeedback.goodForm ||
      JumpingJacksFeedback.repCounted => null,
    };

    final cooldown = snapshot.feedback == JumpingJacksFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new high knees tracker snapshot.
  Future<void> handleHighKnees(
    HighKneesSnapshot snapshot, {
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.voiceEvent == HighKneesSetupVoiceEvent.startCountdown) {
      _lastCue = null;
      await _speakImmediate('Perfect form. Starting in 3, 2, 1, go');
      return;
    }
    if (snapshot.voiceEvent == HighKneesSetupVoiceEvent.cancelCountdown) {
      _lastCue = null;
      await coach.stop();
      return;
    }

    if (snapshot.setupPhase == HighKneesSetupPhase.readyCountdown) {
      return;
    }

    if (snapshot.setupPhase == HighKneesSetupPhase.checkingForm) {
      final setupCue = snapshot.formCheck?.firstFailingCue;
      final isNoPerson =
          setupCue == 'Step into frame' ||
          setupCue == 'Step back so full body shows';
      await _handleCue(
        setupCue,
        cooldown: isNoPerson ? noPersonCooldown : cueCooldown,
        now: timestamp,
      );
      return;
    }

    if (snapshot.repCount < _lastHighKneesReps) {
      _lastHighKneesReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastHighKneesReps) {
      _lastHighKneesReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      HighKneesFeedback.kneesHigher => 'Knees higher',
      HighKneesFeedback.notInPosition => 'Stand straight in view',
      HighKneesFeedback.noPerson => 'Step into frame',
      HighKneesFeedback.ready ||
      HighKneesFeedback.goodForm ||
      HighKneesFeedback.repCounted => null,
    };

    final cooldown = snapshot.feedback == HighKneesFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Processes a new mountain climbers tracker snapshot.
  Future<void> handleMountainClimbers(
    MountainClimbersSnapshot snapshot, {
    DateTime? now,
  }) async {
    final timestamp = now ?? DateTime.now();

    if (snapshot.voiceEvent == MountainClimbersSetupVoiceEvent.startCountdown) {
      _lastCue = null;
      await _speakImmediate('Perfect form. Starting in 3, 2, 1, go');
      return;
    }
    if (snapshot.voiceEvent ==
        MountainClimbersSetupVoiceEvent.cancelCountdown) {
      _lastCue = null;
      await coach.stop();
      return;
    }

    if (snapshot.setupPhase == MountainClimbersSetupPhase.readyCountdown) {
      return;
    }

    if (snapshot.setupPhase == MountainClimbersSetupPhase.checkingForm) {
      final setupCue = snapshot.formCheck?.firstFailingCue;
      final isNoPerson = setupCue == 'Step into frame';
      await _handleCue(
        setupCue,
        cooldown: isNoPerson ? noPersonCooldown : cueCooldown,
        now: timestamp,
      );
      return;
    }

    if (snapshot.repCount < _lastMountainClimbersReps) {
      _lastMountainClimbersReps = snapshot.repCount;
    } else if (snapshot.repCount > _lastMountainClimbersReps) {
      _lastMountainClimbersReps = snapshot.repCount;
      _lastCue = null;
      await _speakImmediate(numberToWord(snapshot.repCount));
      return;
    }

    final cue = switch (snapshot.feedback) {
      MountainClimbersFeedback.kneeToChest => 'Knee to chest',
      MountainClimbersFeedback.notInPosition => 'Get into plank position',
      MountainClimbersFeedback.noPerson => 'Step into frame',
      MountainClimbersFeedback.ready ||
      MountainClimbersFeedback.goodForm ||
      MountainClimbersFeedback.repCounted => null,
    };

    final cooldown = snapshot.feedback == MountainClimbersFeedback.noPerson
        ? noPersonCooldown
        : cueCooldown;
    await _handleCue(cue, cooldown: cooldown, now: timestamp);
  }

  /// Stops speech and resets transition state when switching exercises.
  Future<void> onExerciseChanged() async {
    _lastCue = null;
    await coach.stop();
  }

  /// Stops speech and resets milestone/rep tracking for [exercise].
  Future<void> onReset(WorkoutExercise exercise) async {
    _lastCue = null;
    switch (exercise) {
      case WorkoutExercise.squat:
        _lastSquatReps = 0;
      case WorkoutExercise.pushUp:
        _lastPushUpReps = 0;
      case WorkoutExercise.plank:
        _lastPlankMilestone = 0;
      case WorkoutExercise.lunges:
        _lastLungesReps = 0;
      case WorkoutExercise.jumpingJacks:
        _lastJumpingJacksReps = 0;
      case WorkoutExercise.highKnees:
        _lastHighKneesReps = 0;
      case WorkoutExercise.mountainClimbers:
        _lastMountainClimbersReps = 0;
    }
    await coach.stop();
  }

  /// Stops speech immediately when the camera pauses or screen backgrounds.
  Future<void> stop() => coach.stop();

  Future<void> _handleCue(
    String? cue, {
    required Duration cooldown,
    required DateTime now,
  }) async {
    if (cue == null) {
      _lastCue = null;
      return;
    }

    // Speak only when changing into this cue state.
    if (cue == _lastCue) {
      return;
    }

    _lastCue = cue;

    final lastTime = _lastSpokenAt[cue];
    if (lastTime != null && now.difference(lastTime) < cooldown) {
      return;
    }

    _lastSpokenAt[cue] = now;
    await _speakImmediate(cue);
  }

  Future<void> _speakImmediate(String text) async {
    if (_isMuted) return;
    await coach.speak(text);
  }

  /// Converts a positive rep count into a concise spoken English number word.
  static String numberToWord(int value) {
    if (value < 0 || value >= 100) return '$value';

    const ones = [
      'Zero',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine',
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen',
    ];
    const tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety',
    ];

    if (value < 20) return ones[value];
    final tenPart = tens[value ~/ 10];
    final onePart = value % 10;
    if (onePart == 0) return tenPart;
    return '$tenPart ${ones[onePart].toLowerCase()}';
  }
}
