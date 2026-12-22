import '../entities/scheduled_workout.dart';

/// Repository contract for persisting the weekly workout schedule.
abstract interface class ScheduleRepository {
  /// Streams the week plan keyed by weekday (`1` = Mon ... `7` = Sun).
  Stream<Map<int, ScheduledWorkout>> watchWeekPlan();

  /// Loads the full week plan keyed by weekday (`1` = Mon ... `7` = Sun).
  Future<Map<int, ScheduledWorkout>> getWeekPlan();

  /// Loads the plan for a single [weekday] (`1..7`), or `null` if unplanned.
  Future<ScheduledWorkout?> getDayPlan(int weekday);

  /// Saves (inserts or replaces) the plan for [plan.weekday].
  Future<void> saveDayPlan(ScheduledWorkout plan);

  /// Clears any plan for [weekday] (`1..7`), marking it as "Not planned".
  Future<void> clearDayPlan(int weekday);
}
