import 'workout_session_record.dart';

/// Workout count for a single calendar day (used by the weekly bar chart).
class DailyWorkoutCount {
  const DailyWorkoutCount({required this.date, required this.count});

  /// Midnight local date for this bucket.
  final DateTime date;
  final int count;
}

/// Sessions grouped under a single calendar day.
class DayWorkoutGroup {
  const DayWorkoutGroup({required this.day, required this.sessions});

  /// Midnight local date representing the group header.
  final DateTime day;
  final List<WorkoutSessionRecord> sessions;
}

/// Aggregated statistics displayed on the History tab.
class HistorySummary {
  const HistorySummary({
    required this.totalWorkouts,
    required this.totalReps,
    required this.totalPlankSeconds,
    required this.weeklyCounts,
    required this.groupedByDay,
    this.weeklyCalories,
    this.hasEstimatedWeeklyCalories = false,
  });

  final int totalWorkouts;
  final int totalReps;
  final int totalPlankSeconds;

  /// Sum of recorded calories over the last 7 days, or `null` if none recorded.
  final double? weeklyCalories;

  /// Whether any session contributing to [weeklyCalories] used default weight.
  final bool hasEstimatedWeeklyCalories;

  /// Exactly 7 entries ordered oldest -> newest ending at today.
  final List<DailyWorkoutCount> weeklyCounts;

  /// Sessions grouped by local calendar day, newest day first.
  final List<DayWorkoutGroup> groupedByDay;

  /// Builds a [HistorySummary] from a list of sessions.
  factory HistorySummary.fromSessions(
    List<WorkoutSessionRecord> sessions, {
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekStart = DateTime(today.year, today.month, today.day - 6);

    var totalReps = 0;
    var totalPlankSeconds = 0;
    var weeklyCaloriesSum = 0.0;
    var hasWeeklyCalories = false;
    var hasEstimatedWeeklyCalories = false;
    final countsByDay = <DateTime, int>{};
    final groupsMap = <DateTime, List<WorkoutSessionRecord>>{};

    for (final session in sessions) {
      totalReps += session.reps;
      totalPlankSeconds += session.plankDuration.inSeconds;

      final localEnded = session.endedAt.toLocal();
      final dayKey = DateTime(localEnded.year, localEnded.month, localEnded.day);
      countsByDay[dayKey] = (countsByDay[dayKey] ?? 0) + 1;
      groupsMap.putIfAbsent(dayKey, () => []).add(session);

      final inLastSevenDays = !dayKey.isBefore(weekStart) && !dayKey.isAfter(today);
      final kcal = session.caloriesBurned;
      if (inLastSevenDays && kcal != null) {
        weeklyCaloriesSum += kcal;
        hasWeeklyCalories = true;
        if (session.caloriesEstimated) {
          hasEstimatedWeeklyCalories = true;
        }
      }
    }

    final weeklyCounts = <DailyWorkoutCount>[];
    for (var offset = 6; offset >= 0; offset--) {
      final day = DateTime(today.year, today.month, today.day - offset);
      weeklyCounts.add(
        DailyWorkoutCount(date: day, count: countsByDay[day] ?? 0),
      );
    }

    final sortedDays = groupsMap.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    final groupedByDay = [
      for (final day in sortedDays)
        DayWorkoutGroup(
          day: day,
          sessions: List.unmodifiable(
            groupsMap[day]!..sort((a, b) => b.endedAt.compareTo(a.endedAt)),
          ),
        ),
    ];

    return HistorySummary(
      totalWorkouts: sessions.length,
      totalReps: totalReps,
      totalPlankSeconds: totalPlankSeconds,
      weeklyCalories: hasWeeklyCalories ? weeklyCaloriesSum : null,
      hasEstimatedWeeklyCalories: hasEstimatedWeeklyCalories,
      weeklyCounts: List.unmodifiable(weeklyCounts),
      groupedByDay: List.unmodifiable(groupedByDay),
    );
  }
}
