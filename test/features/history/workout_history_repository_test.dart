import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/data/datasources/app_database.dart';
import 'package:form_ai/features/history/data/repositories/drift_workout_history_repository.dart';
import 'package:form_ai/features/history/domain/entities/history_summary.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';

void main() {
  late AppDatabase db;
  late DriftWorkoutHistoryRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DriftWorkoutHistoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('DriftWorkoutHistoryRepository', () {
    test('saves and reads squat, push-up, and plank sessions newest first', () async {
      final t0 = DateTime(2026, 12, 19, 8, 0);
      final t1 = DateTime(2026, 12, 20, 7, 30);
      final t2 = DateTime(2026, 12, 20, 9, 15);

      final id1 = await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.squat,
          startedAt: t0,
          endedAt: t0.add(const Duration(minutes: 5)),
          reps: 15,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 5),
        ),
      );
      final id2 = await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.pushUp,
          startedAt: t1,
          endedAt: t1.add(const Duration(minutes: 3)),
          reps: 20,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 3),
        ),
      );
      final id3 = await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.plank,
          startedAt: t2,
          endedAt: t2.add(const Duration(seconds: 75)),
          reps: 0,
          plankDuration: const Duration(seconds: 60),
          sessionDuration: const Duration(seconds: 75),
        ),
      );

      final sessions = await repository.getSessions();
      expect(sessions, hasLength(3));
      expect(sessions.map((s) => s.id), [id3, id2, id1]);

      expect(sessions[0].exercise, WorkoutExercise.plank);
      expect(sessions[0].plankDuration, const Duration(seconds: 60));
      expect(sessions[0].synced, isFalse);

      expect(sessions[1].exercise, WorkoutExercise.pushUp);
      expect(sessions[1].reps, 20);

      expect(sessions[2].exercise, WorkoutExercise.squat);
      expect(sessions[2].reps, 15);
    });

    test('watchSessions emits updates after save and delete', () async {
      final emitted = <List<WorkoutSessionRecord>>[];
      final sub = repository.watchSessions().listen(emitted.add);
      addTearDown(sub.cancel);

      await Future<void>.delayed(Duration.zero);
      final now = DateTime(2026, 12, 20, 10, 0);
      final id = await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.squat,
          startedAt: now,
          endedAt: now.add(const Duration(minutes: 2)),
          reps: 12,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 2),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emitted.last, hasLength(1));
      expect(emitted.last.single.reps, 12);

      await repository.deleteSession(id);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(emitted.last, isEmpty);
    });

    test('HistorySummary groups sessions by day and computes weekly counts', () async {
      final reference = DateTime(2026, 12, 20, 18, 0);
      await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.squat,
          startedAt: DateTime(2026, 12, 20, 8, 0),
          endedAt: DateTime(2026, 12, 20, 8, 5),
          reps: 10,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 5),
        ),
      );
      await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.pushUp,
          startedAt: DateTime(2026, 12, 20, 16, 0),
          endedAt: DateTime(2026, 12, 20, 16, 4),
          reps: 15,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 4),
        ),
      );
      await repository.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.plank,
          startedAt: DateTime(2026, 12, 18, 9, 0),
          endedAt: DateTime(2026, 12, 18, 9, 1),
          reps: 0,
          plankDuration: const Duration(seconds: 45),
          sessionDuration: const Duration(minutes: 1),
        ),
      );

      final sessions = await repository.getSessions();
      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: reference,
      );

      expect(summary.totalWorkouts, 3);
      expect(summary.totalReps, 25);
      expect(summary.totalPlankSeconds, 45);
      expect(summary.groupedByDay, hasLength(2));
      expect(summary.groupedByDay[0].sessions, hasLength(2));
      expect(summary.groupedByDay[1].sessions, hasLength(1));

      expect(summary.weeklyCounts, hasLength(7));
      expect(summary.weeklyCounts.last.count, 2); // Dec 20
      expect(summary.weeklyCounts[4].count, 1); // Dec 18
      expect(summary.weeklyCounts[5].count, 0); // Dec 19

      expect(summary.monthlyWeeklyCounts, hasLength(4));
      expect(summary.monthlyWeeklyCounts.last.count, 3);
      expect(summary.monthlyWeeklyCounts.first.count, 0);

      expect(summary.streak.currentStreak, 1);
      expect(summary.streak.bestStreak, 1);

      expect(summary.personalBests.maxSquats, 10);
      expect(summary.personalBests.maxPushUps, 15);
      expect(summary.personalBests.longestPlankSeconds, 45);
    });
  });
}
