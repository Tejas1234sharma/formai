import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/data/datasources/app_database.dart'
    as db;
import 'package:form_ai/features/history/data/repositories/drift_workout_history_repository.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/profile/data/repositories/drift_profile_repository.dart';
import 'package:form_ai/features/profile/domain/entities/user_profile.dart';
import 'package:form_ai/features/schedule/data/repositories/drift_schedule_repository.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('DriftProfileRepository', () {
    late db.AppDatabase database;
    late DriftProfileRepository repository;

    setUp(() {
      database = db.AppDatabase(NativeDatabase.memory());
      repository = DriftProfileRepository(database);
    });

    tearDown(() async {
      await database.close();
    });

    test('saves, updates, and reads a single user profile', () async {
      expect(await repository.getProfile(), isNull);

      final now = DateTime(2026, 12, 22, 10, 0);
      await repository.saveProfile(
        UserProfile(
          name: '  Aarav  ',
          age: 25,
          heightCm: 175,
          weightKg: 70,
          goal: FitnessGoal.buildMuscle,
          updatedAt: now,
        ),
      );

      final loaded = await repository.getProfile();
      expect(loaded, isNotNull);
      expect(loaded!.name, 'Aarav');
      expect(loaded.age, 25);
      expect(loaded.heightCm, 175);
      expect(loaded.weightKg, 70);
      expect(loaded.goal, FitnessGoal.buildMuscle);
      expect(loaded.bmi!.category, BmiCategory.normal);

      // Updating overwrites the single profile row.
      await repository.saveProfile(
        UserProfile(
          name: 'Aarav S',
          age: 26,
          heightCm: 175,
          weightKg: 68,
          goal: FitnessGoal.loseFat,
          updatedAt: now.add(const Duration(days: 1)),
        ),
      );

      final updated = await repository.getProfile();
      expect(updated!.name, 'Aarav S');
      expect(updated.age, 26);
      expect(updated.weightKg, 68);
      expect(updated.goal, FitnessGoal.loseFat);
    });

    test('migrates v2 database to v3 preserving old rows with null calories', () async {
      final rawDb = sqlite3.openInMemory();
      rawDb.execute('''
        CREATE TABLE workout_sessions (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          exercise_type TEXT NOT NULL,
          started_at INTEGER NOT NULL,
          ended_at INTEGER NOT NULL,
          reps INTEGER NOT NULL DEFAULT 0,
          plank_duration_sec INTEGER NOT NULL DEFAULT 0,
          session_duration_sec INTEGER NOT NULL,
          synced INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL
        );
      ''');
      rawDb.execute('''
        CREATE TABLE scheduled_workouts (
          weekday INTEGER NOT NULL PRIMARY KEY,
          workout_type TEXT NOT NULL,
          target_value INTEGER,
          reminder_hour INTEGER,
          reminder_minute INTEGER,
          updated_at INTEGER NOT NULL
        );
      ''');
      final ts = DateTime(2026, 12, 20, 8, 0).millisecondsSinceEpoch ~/ 1000;
      rawDb.execute(
        '''
        INSERT INTO workout_sessions (
          exercise_type, started_at, ended_at, reps,
          plank_duration_sec, session_duration_sec, synced, updated_at
        ) VALUES ('squat', $ts, ${ts + 240}, 16, 0, 240, 0, $ts);
        ''',
      );
      rawDb.execute(
        '''
        INSERT INTO scheduled_workouts (
          weekday, workout_type, target_value, updated_at
        ) VALUES (1, 'squat', 20, $ts);
        ''',
      );
      rawDb.execute('PRAGMA user_version = 2;');

      final migrated = db.AppDatabase(
        NativeDatabase.opened(rawDb, closeUnderlyingOnClose: true),
      );
      addTearDown(migrated.close);

      // Existing history session must survive with null caloriesBurned.
      final historyRepo = DriftWorkoutHistoryRepository(migrated);
      final sessions = await historyRepo.getSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.exercise, WorkoutExercise.squat);
      expect(sessions.single.caloriesBurned, isNull);
      expect(sessions.single.caloriesEstimated, isFalse);

      // Existing schedule row must survive.
      final scheduleRepo = DriftScheduleRepository(migrated);
      final monday = await scheduleRepo.getDayPlan(DateTime.monday);
      expect(monday, isNotNull);
      expect(monday!.targetValue, 20);

      // New session with calories saves cleanly.
      await historyRepo.saveSession(
        NewWorkoutSession(
          exercise: WorkoutExercise.pushUp,
          startedAt: DateTime(2026, 12, 22, 9, 0),
          endedAt: DateTime(2026, 12, 22, 9, 5),
          reps: 15,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 5),
          caloriesBurned: 22.17,
          caloriesEstimated: true,
        ),
      );
      final afterInsert = await historyRepo.getSessions();
      expect(afterInsert, hasLength(2));
      expect(afterInsert.first.caloriesBurned, closeTo(22.17, 0.01));
      expect(afterInsert.first.caloriesEstimated, isTrue);

      // New user_profiles table works cleanly.
      final profileRepo = DriftProfileRepository(migrated);
      await profileRepo.saveProfile(
        UserProfile(
          name: 'Maya',
          age: 28,
          heightCm: 165,
          weightKg: 60,
          goal: FitnessGoal.stayFit,
          updatedAt: DateTime(2026, 12, 22, 9, 10),
        ),
      );
      final savedProfile = await profileRepo.getProfile();
      expect(savedProfile!.name, 'Maya');
      expect(savedProfile.weightKg, 60);
    });
  });
}
