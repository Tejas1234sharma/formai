import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/data/datasources/app_database.dart'
    as db;
import 'package:form_ai/features/history/data/repositories/drift_workout_history_repository.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/schedule/data/repositories/drift_schedule_repository.dart';
import 'package:form_ai/features/schedule/domain/entities/scheduled_workout.dart';
import 'package:form_ai/features/schedule/domain/usecases/schedule_completion_matcher.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart';

void main() {
  group('DriftScheduleRepository', () {
    late db.AppDatabase database;
    late DriftScheduleRepository repository;

    setUp(() {
      database = db.AppDatabase(NativeDatabase.memory());
      repository = DriftScheduleRepository(database);
    });

    tearDown(() async {
      await database.close();
    });

    test('saves, updates, loads, and clears a day plan', () async {
      final now = DateTime(2026, 12, 22, 9, 0);

      await repository.saveDayPlan(
        ScheduledWorkout(
          weekday: DateTime.monday,
          type: ScheduledWorkoutType.squat,
          targetValue: 20,
          reminderHour: 7,
          reminderMinute: 30,
          updatedAt: now,
        ),
      );
      await repository.saveDayPlan(
        ScheduledWorkout(
          weekday: DateTime.wednesday,
          type: ScheduledWorkoutType.plank,
          targetValue: 60,
          updatedAt: now,
        ),
      );
      await repository.saveDayPlan(
        ScheduledWorkout(
          weekday: DateTime.sunday,
          type: ScheduledWorkoutType.rest,
          updatedAt: now,
        ),
      );

      final monday = await repository.getDayPlan(DateTime.monday);
      expect(monday, isNotNull);
      expect(monday!.type, ScheduledWorkoutType.squat);
      expect(monday.targetValue, 20);
      expect(monday.formattedTarget, '20 reps');
      expect(monday.formattedReminderTime, '7:30 AM');

      final wednesday = await repository.getDayPlan(DateTime.wednesday);
      expect(wednesday!.formattedTarget, '01:00 hold');
      expect(wednesday.hasReminder, isFalse);

      // Update Monday in place -> conflict replaces cleanly.
      await repository.saveDayPlan(
        ScheduledWorkout(
          weekday: DateTime.monday,
          type: ScheduledWorkoutType.pushUp,
          targetValue: 15,
          reminderHour: 18,
          reminderMinute: 0,
          updatedAt: now.add(const Duration(minutes: 5)),
        ),
      );
      final updatedMonday = await repository.getDayPlan(DateTime.monday);
      expect(updatedMonday!.type, ScheduledWorkoutType.pushUp);
      expect(updatedMonday.targetValue, 15);
      expect(updatedMonday.formattedReminderTime, '6:00 PM');

      // Clear Monday -> null.
      await repository.clearDayPlan(DateTime.monday);
      expect(await repository.getDayPlan(DateTime.monday), isNull);

      final week = await repository.getWeekPlan();
      expect(week.keys.toList(), [DateTime.wednesday, DateTime.sunday]);
    });

    test('migrates v1 database to v2 without losing history rows', () async {
      final rawDb = sqlite3.openInMemory();
      // Create exact v1 schema and seed one WorkoutSessions row.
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
      final ts = DateTime(2026, 12, 20, 8, 0).millisecondsSinceEpoch ~/ 1000;
      rawDb.execute(
        '''
        INSERT INTO workout_sessions (
          exercise_type, started_at, ended_at, reps,
          plank_duration_sec, session_duration_sec, synced, updated_at
        ) VALUES ('squat', $ts, ${ts + 300}, 18, 0, 300, 0, $ts);
        ''',
      );
      rawDb.execute('PRAGMA user_version = 1;');

      final migrated = db.AppDatabase(
        NativeDatabase.opened(rawDb, closeUnderlyingOnClose: true),
      );
      addTearDown(migrated.close);

      // History row must survive intact.
      final historyRepo = DriftWorkoutHistoryRepository(migrated);
      final sessions = await historyRepo.getSessions();
      expect(sessions, hasLength(1));
      expect(sessions.single.exercise, WorkoutExercise.squat);
      expect(sessions.single.reps, 18);

      // New scheduled_workouts table must exist and accept writes.
      final scheduleRepo = DriftScheduleRepository(migrated);
      await scheduleRepo.saveDayPlan(
        ScheduledWorkout(
          weekday: DateTime.tuesday,
          type: ScheduledWorkoutType.pushUp,
          targetValue: 12,
          updatedAt: DateTime(2026, 12, 22),
        ),
      );
      final loaded = await scheduleRepo.getDayPlan(DateTime.tuesday);
      expect(loaded!.type, ScheduledWorkoutType.pushUp);
      expect(loaded.targetValue, 12);
    });
  });

  group('ScheduleCompletionMatcher', () {
    final now = DateTime(2026, 12, 22, 15, 0); // Tuesday

    WorkoutSessionRecord makeSession({
      required int id,
      required WorkoutExercise exercise,
      required DateTime endedAt,
    }) {
      return WorkoutSessionRecord(
        id: id,
        exercise: exercise,
        startedAt: endedAt.subtract(const Duration(minutes: 2)),
        endedAt: endedAt,
        reps: exercise == WorkoutExercise.plank ? 0 : 12,
        plankDuration: exercise == WorkoutExercise.plank
            ? const Duration(seconds: 45)
            : Duration.zero,
        sessionDuration: const Duration(minutes: 2),
        synced: false,
        updatedAt: endedAt,
      );
    }

    test('matches by local date only and ignores wrong exercise or rest day', () {
      final tuesdaySquat = ScheduledWorkout(
        weekday: DateTime.tuesday,
        type: ScheduledWorkoutType.squat,
        targetValue: 15,
        updatedAt: now,
      );
      final tuesdayRest = ScheduledWorkout(
        weekday: DateTime.tuesday,
        type: ScheduledWorkoutType.rest,
        updatedAt: now,
      );

      final matchingSession = makeSession(
        id: 1,
        exercise: WorkoutExercise.squat,
        endedAt: DateTime(2026, 12, 22, 6, 30),
      );
      final yesterdaySession = makeSession(
        id: 2,
        exercise: WorkoutExercise.squat,
        endedAt: DateTime(2026, 12, 21, 23, 55),
      );
      final wrongExercise = makeSession(
        id: 3,
        exercise: WorkoutExercise.pushUp,
        endedAt: DateTime(2026, 12, 22, 10, 0),
      );

      expect(
        ScheduleCompletionMatcher.isPlanCompletedOnDate(
          plan: tuesdaySquat,
          sessions: [matchingSession],
          date: now,
        ),
        isTrue,
      );
      expect(
        ScheduleCompletionMatcher.isPlanCompletedOnDate(
          plan: tuesdaySquat,
          sessions: [yesterdaySession, wrongExercise],
          date: now,
        ),
        isFalse,
      );
      expect(
        ScheduleCompletionMatcher.isPlanCompletedOnDate(
          plan: tuesdayRest,
          sessions: [matchingSession],
          date: now,
        ),
        isFalse,
      );
    });

    test('computes completed weekdays for the current Mon-Sun week', () {
      final weekPlan = {
        DateTime.monday: ScheduledWorkout(
          weekday: DateTime.monday,
          type: ScheduledWorkoutType.squat,
          updatedAt: now,
        ),
        DateTime.tuesday: ScheduledWorkout(
          weekday: DateTime.tuesday,
          type: ScheduledWorkoutType.pushUp,
          updatedAt: now,
        ),
        DateTime.wednesday: ScheduledWorkout(
          weekday: DateTime.wednesday,
          type: ScheduledWorkoutType.plank,
          updatedAt: now,
        ),
      };
      final sessions = [
        // Monday Dec 21 -> completed!
        makeSession(
          id: 1,
          exercise: WorkoutExercise.squat,
          endedAt: DateTime(2026, 12, 21, 8, 0),
        ),
        // Last week's Tuesday Dec 15 -> must NOT count for current week!
        makeSession(
          id: 2,
          exercise: WorkoutExercise.pushUp,
          endedAt: DateTime(2026, 12, 15, 8, 0),
        ),
      ];

      final completed =
          ScheduleCompletionMatcher.completedWeekdaysForCurrentWeek(
            weekPlan: weekPlan,
            sessions: sessions,
            referenceDate: now,
          );
      expect(completed, {DateTime.monday});
    });
  });
}
