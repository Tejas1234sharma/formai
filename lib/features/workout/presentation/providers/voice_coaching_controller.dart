import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/speak_voice_coach.dart';
import '../../domain/entities/high_knees_state.dart';
import '../../domain/entities/jumping_jacks_state.dart';
import '../../domain/entities/lunges_state.dart';
import '../../domain/entities/mountain_climbers_state.dart';
import '../../domain/entities/plank_state.dart';
import '../../domain/entities/push_up_state.dart';
import '../../domain/entities/squat_state.dart';
import '../../domain/entities/workout_exercise.dart';
import '../../domain/repositories/voice_coach.dart';
import '../../domain/usecases/voice_coaching_policy.dart';

part 'voice_coaching_controller.g.dart';

/// Injectable [VoiceCoach] provider (override with a fake in tests).
@riverpod
VoiceCoach voiceCoach(Ref ref) {
  return SpeakVoiceCoach();
}

/// Manages voice coaching mute state (default unmuted) and enforces speaking
/// rules through [VoiceCoachingPolicy].
@riverpod
class VoiceCoachingController extends _$VoiceCoachingController {
  late VoiceCoachingPolicy _policy;

  @override
  bool build() {
    final coach = ref.watch(voiceCoachProvider);
    _policy = VoiceCoachingPolicy(coach: coach, isMuted: false);

    unawaited(coach.initialize());
    ref.onDispose(() {
      unawaited(coach.dispose());
    });

    // State represents `isMuted` (false = speaker ON by default).
    return false;
  }

  /// Toggles voice coaching between unmuted and muted, stopping speech on mute.
  void toggleMute() {
    final nextMuted = !state;
    state = nextMuted;
    unawaited(_policy.setMuted(nextMuted));
  }

  /// Evaluates a new squat snapshot for rep counts or form cues.
  void onSquatUpdate(SquatSnapshot snapshot) {
    unawaited(_policy.handleSquat(snapshot));
  }

  /// Evaluates a new push-up snapshot for rep counts or form cues.
  void onPushUpUpdate(PushUpSnapshot snapshot) {
    unawaited(_policy.handlePushUp(snapshot));
  }

  /// Evaluates a new plank snapshot for 10s milestones or form-break cues.
  void onPlankUpdate(PlankSnapshot snapshot) {
    unawaited(_policy.handlePlank(snapshot));
  }

  /// Evaluates a new lunges snapshot for setup cues, countdown, or rep counts.
  void onLungesUpdate(LungesSnapshot snapshot) {
    unawaited(_policy.handleLunges(snapshot));
  }

  /// Evaluates a new jumping jacks snapshot for setup cues, countdown, or reps.
  void onJumpingJacksUpdate(JumpingJacksSnapshot snapshot) {
    unawaited(_policy.handleJumpingJacks(snapshot));
  }

  /// Evaluates a new high knees snapshot for setup cues, countdown, or reps.
  void onHighKneesUpdate(HighKneesSnapshot snapshot) {
    unawaited(_policy.handleHighKnees(snapshot));
  }

  /// Evaluates a new mountain climbers snapshot for cues, countdown, or reps.
  void onMountainClimbersUpdate(MountainClimbersSnapshot snapshot) {
    unawaited(_policy.handleMountainClimbers(snapshot));
  }

  /// Stops speech immediately when switching exercises.
  void onExerciseChanged() {
    unawaited(_policy.onExerciseChanged());
  }

  /// Stops speech and resets milestone tracking for [exercise].
  void onReset(WorkoutExercise exercise) {
    unawaited(_policy.onReset(exercise));
  }

  /// Stops speech immediately when the camera pauses or app backgrounds.
  void stopSpeaking() {
    unawaited(_policy.stop());
  }
}
