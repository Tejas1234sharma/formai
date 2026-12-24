import '../../../history/domain/entities/workout_session_record.dart';
import '../entities/scheduled_workout.dart';

/// Pure-Dart matcher determining whether planned workouts were completed on a
/// given local calendar date (ignores time-of-day).
abstract final class ScheduleCompletionMatcher {
  /// True when [plan] is an active exercise and at least one session in
  /// [sessions] ended on the same **local date** as [date] with the same
  /// exercise type.
  static bool isPlanCompletedOnDate({
    required ScheduledWorkout? plan,
    required List<WorkoutSessionRecord> sessions,
    required DateTime date,
  }) {
    if (plan == null || plan.isRest) return false;
    final targetExercise = plan.toWorkoutExercise();
    if (targetExercise == null) return false;

    final targetDate = _localDateOnly(date);
    for (final session in sessions) {
      if (session.isCustomExercise) continue;
      if (session.exercise != targetExercise) continue;
      if (_localDateOnly(session.endedAt) == targetDate) {
        return true;
      }
    }
    return false;
  }

  /// Returns the set of weekdays (`1..7`) in the Mon–Sun week containing
  /// [referenceDate] whose planned workout was completed on that day.
  static Set<int> completedWeekdaysForCurrentWeek({
    required Map<int, ScheduledWorkout> weekPlan,
    required List<WorkoutSessionRecord> sessions,
    required DateTime referenceDate,
  }) {
    final localRef = referenceDate.toLocal();
    final monday = DateTime(
      localRef.year,
      localRef.month,
      localRef.day - (localRef.weekday - 1),
    );

    final completed = <int>{};
    for (var weekday = 1; weekday <= 7; weekday++) {
      final plan = weekPlan[weekday];
      final dayDate = DateTime(monday.year, monday.month, monday.day + weekday - 1);
      if (isPlanCompletedOnDate(
        plan: plan,
        sessions: sessions,
        date: dayDate,
      )) {
        completed.add(weekday);
      }
    }
    return completed;
  }

  static DateTime _localDateOnly(DateTime value) {
    final local = value.toLocal();
    return DateTime(local.year, local.month, local.day);
  }
}
