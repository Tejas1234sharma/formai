import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/workout/domain/entities/plank_state.dart';
import 'package:form_ai/features/workout/domain/entities/push_up_state.dart';
import 'package:form_ai/features/workout/domain/entities/squat_state.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:form_ai/features/workout/domain/repositories/voice_coach.dart';
import 'package:form_ai/features/workout/domain/usecases/voice_coaching_policy.dart';

class FakeVoiceCoach implements VoiceCoach {
  final List<String> spoken = [];
  int initializeCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;

  @override
  Future<void> initialize() async {
    initializeCalls++;
  }

  @override
  Future<void> speak(String text) async {
    spoken.add(text);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

void main() {
  group('VoiceCoachingPolicy', () {
    test('speaks only rep number words on squat and push-up increments', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 1,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0,
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 2,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 2)),
      );
      await policy.handlePushUp(
        const PushUpSnapshot(
          repCount: 1,
          phase: PushUpPhase.up,
          feedback: PushUpFeedback.repCounted,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 3)),
      );

      expect(coach.spoken, ['One', 'Two', 'One']);
    });

    test('rep number speaks immediately even right after a cue', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.descending,
          feedback: SquatFeedback.goDeeper,
          isTracking: true,
        ),
        now: t0,
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 1,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0.add(const Duration(milliseconds: 500)),
      );

      expect(coach.spoken, ['Go deeper', 'One']);
    });

    test('does not repeat identical feedback and enforces 4s cue cooldown', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      // Repeated identical feedback -> speaks once only.
      for (var i = 0; i < 5; i++) {
        await policy.handleSquat(
          const SquatSnapshot(
            repCount: 0,
            phase: SquatPhase.descending,
            feedback: SquatFeedback.goDeeper,
            isTracking: true,
          ),
          now: t0.add(Duration(seconds: i * 2)),
        );
      }
      expect(coach.spoken, ['Go deeper']);

      // Change away and back inside 4s cooldown -> silent.
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.bottom,
          feedback: SquatFeedback.goodDepth,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.descending,
          feedback: SquatFeedback.goDeeper,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 3)),
      );
      expect(coach.spoken, ['Go deeper']);

      // Change away and back after >= 4s -> speaks again.
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.bottom,
          feedback: SquatFeedback.goodDepth,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 4)),
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.descending,
          feedback: SquatFeedback.goDeeper,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );
      expect(coach.spoken, ['Go deeper', 'Go deeper']);
    });

    test('limits Step into frame to at most once every 10 seconds', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.noPerson,
          isTracking: false,
        ),
        now: t0,
      );
      // Leave and re-enter noPerson at t0 + 5s -> blocked by 10s cooldown.
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.ready,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 3)),
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.noPerson,
          isTracking: false,
        ),
        now: t0.add(const Duration(seconds: 5)),
      );
      expect(coach.spoken, ['Step into frame']);

      // Re-enter at t0 + 11s -> allowed.
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.ready,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 10)),
      );
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 0,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.noPerson,
          isTracking: false,
        ),
        now: t0.add(const Duration(seconds: 11)),
      );
      expect(coach.spoken, ['Step into frame', 'Step into frame']);
    });

    test('announces plank 10s milestones and does not announce resume', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 9),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0,
      );
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 10),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );
      // Repeated frames at 10s must not repeat.
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 10),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0.add(const Duration(milliseconds: 1200)),
      );
      // Form break cue.
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 12),
          isRunning: false,
          feedback: PlankFeedback.hipsTooLow,
        ),
        now: t0.add(const Duration(seconds: 3)),
      );
      // Resuming good form must NOT speak anything.
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 12),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0.add(const Duration(seconds: 4)),
      );
      // Next milestone at 20s speaks.
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 20),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0.add(const Duration(seconds: 12)),
      );

      expect(coach.spoken, ['10 seconds', 'Hips too low', '20 seconds']);
    });

    test('mute stops speech immediately and silences all events', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.setMuted(true);
      expect(coach.stopCalls, 1);

      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 1,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0,
      );
      await policy.handlePushUp(
        const PushUpSnapshot(
          repCount: 0,
          phase: PushUpPhase.descending,
          feedback: PushUpFeedback.goLower,
          isTracking: true,
        ),
        now: t0,
      );
      await policy.handlePlank(
        const PlankSnapshot(
          elapsed: Duration(seconds: 10),
          isRunning: true,
          feedback: PlankFeedback.goodForm,
        ),
        now: t0,
      );

      expect(coach.spoken, isEmpty);
    });

    test('exercise switch and reset stop speech and reset only target exercise', () async {
      final coach = FakeVoiceCoach();
      final policy = VoiceCoachingPolicy(coach: coach);
      final t0 = DateTime(2026, 12, 20, 17, 25);

      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 2,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0,
      );
      await policy.onExerciseChanged();
      expect(coach.stopCalls, 1);

      await policy.onReset(WorkoutExercise.pushUp);
      expect(coach.stopCalls, 2);

      // Squat count stayed at 2, so receiving repCount=2 again does NOT repeat.
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 2,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.ready,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 1)),
      );
      expect(coach.spoken, ['Two']);

      // Resetting squat lets rep 1 be spoken again.
      await policy.onReset(WorkoutExercise.squat);
      await policy.handleSquat(
        const SquatSnapshot(
          repCount: 1,
          phase: SquatPhase.standing,
          feedback: SquatFeedback.repCounted,
          isTracking: true,
        ),
        now: t0.add(const Duration(seconds: 2)),
      );
      expect(coach.spoken, ['Two', 'One']);
    });

    test('numberToWord handles teens, tens, compounds, and large values', () {
      expect(VoiceCoachingPolicy.numberToWord(1), 'One');
      expect(VoiceCoachingPolicy.numberToWord(12), 'Twelve');
      expect(VoiceCoachingPolicy.numberToWord(20), 'Twenty');
      expect(VoiceCoachingPolicy.numberToWord(24), 'Twenty four');
      expect(VoiceCoachingPolicy.numberToWord(105), '105');
    });
  });
}
