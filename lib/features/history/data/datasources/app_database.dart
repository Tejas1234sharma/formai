import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Local SQLite table for completed workout sessions.
///
/// Mirrors the planned Supabase Postgres schema (`synced` and `updatedAt`
/// support future offline-first last-write-wins sync).
class WorkoutSessions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Stores `WorkoutExercise.name` (`squat`, `pushUp`, `plank`).
  TextColumn get exerciseType => text()();

  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get endedAt => dateTime()();

  IntColumn get reps => integer().withDefault(const Constant(0))();
  IntColumn get plankDurationSec => integer().withDefault(const Constant(0))();
  IntColumn get sessionDurationSec => integer()();

  BoolColumn get synced => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Local SQLite table storing the weekly workout schedule (`weekday` 1..7).
///
/// Added in schema version 2 without modifying [WorkoutSessions].
class ScheduledWorkouts extends Table {
  /// ISO weekday (`1` = Monday ... `7` = Sunday). Primary key ensures at most
  /// one planned workout per day.
  IntColumn get weekday => integer()();

  /// Stores `ScheduledWorkoutType.name` (`squat`, `pushUp`, `plank`, `rest`).
  TextColumn get workoutType => text()();

  /// Target reps (Squat/Push-up) or target hold seconds (Plank).
  IntColumn get targetValue => integer().nullable()();

  /// Local reminder hour (`0..23`), or `null` when reminders are disabled.
  IntColumn get reminderHour => integer().nullable()();

  /// Local reminder minute (`0..59`), or `null` when reminders are disabled.
  IntColumn get reminderMinute => integer().nullable()();

  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {weekday};
}

/// Application Drift database.
@DriftDatabase(tables: [WorkoutSessions, ScheduledWorkouts])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Add only the new table so existing WorkoutSessions rows stay intact.
        await m.createTable(scheduledWorkouts);
      }
    },
  );

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'form_ai_db');
  }
}
