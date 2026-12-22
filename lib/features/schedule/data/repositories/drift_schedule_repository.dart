import 'package:drift/drift.dart';

import '../../../history/data/datasources/app_database.dart' as db;
import '../../domain/entities/scheduled_workout.dart';
import '../../domain/repositories/schedule_repository.dart';

/// Drift-backed implementation of [ScheduleRepository].
class DriftScheduleRepository implements ScheduleRepository {
  DriftScheduleRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<Map<int, ScheduledWorkout>> watchWeekPlan() {
    final query = _database.select(_database.scheduledWorkouts)
      ..orderBy([(row) => OrderingTerm.asc(row.weekday)]);

    return query.watch().map(_rowsToMap);
  }

  @override
  Future<Map<int, ScheduledWorkout>> getWeekPlan() async {
    final query = _database.select(_database.scheduledWorkouts)
      ..orderBy([(row) => OrderingTerm.asc(row.weekday)]);

    final rows = await query.get();
    return _rowsToMap(rows);
  }

  @override
  Future<ScheduledWorkout?> getDayPlan(int weekday) async {
    final query = _database.select(_database.scheduledWorkouts)
      ..where((row) => row.weekday.equals(weekday));

    final row = await query.getSingleOrNull();
    return row == null ? null : _toEntity(row);
  }

  @override
  Future<void> saveDayPlan(ScheduledWorkout plan) {
    return _database
        .into(_database.scheduledWorkouts)
        .insertOnConflictUpdate(
          db.ScheduledWorkoutsCompanion.insert(
            weekday: Value(plan.weekday),
            workoutType: plan.type.name,
            targetValue: Value(plan.isRest ? null : plan.targetValue),
            reminderHour: Value(plan.isRest ? null : plan.reminderHour),
            reminderMinute: Value(plan.isRest ? null : plan.reminderMinute),
            updatedAt: plan.updatedAt,
          ),
        );
  }

  @override
  Future<void> clearDayPlan(int weekday) {
    return (_database.delete(
      _database.scheduledWorkouts,
    )..where((row) => row.weekday.equals(weekday))).go();
  }

  Map<int, ScheduledWorkout> _rowsToMap(List<db.ScheduledWorkout> rows) {
    return {for (final row in rows) row.weekday: _toEntity(row)};
  }

  ScheduledWorkout _toEntity(db.ScheduledWorkout row) {
    return ScheduledWorkout(
      weekday: row.weekday,
      type: ScheduledWorkoutType.fromName(row.workoutType),
      targetValue: row.targetValue,
      reminderHour: row.reminderHour,
      reminderMinute: row.reminderMinute,
      updatedAt: row.updatedAt,
    );
  }
}
