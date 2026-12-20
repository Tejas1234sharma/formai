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

/// Application Drift database.
@DriftDatabase(tables: [WorkoutSessions])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'form_ai_db');
  }
}
