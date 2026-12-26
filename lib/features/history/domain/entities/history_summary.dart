import '../../../workout/domain/entities/workout_exercise.dart';
import '../usecases/streak_calculator.dart';
import 'workout_session_record.dart';

/// Workout count for a single calendar day (used by the weekly bar chart).
class DailyWorkoutCount {
  const DailyWorkoutCount({required this.date, required this.count});

  /// Midnight local date for this bucket.
  final DateTime date;
  final int count;
}

/// Workout count for a 7-day window (used by the monthly bar chart).
class WeeklyWorkoutCount {
  const WeeklyWorkoutCount({
    required this.weekStart,
    required this.weekEnd,
    required this.count,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final int count;
}

/// Best single-session achievements across all saved workouts.
class PersonalBests {
  const PersonalBests({
    required this.maxSquats,
    required this.maxPushUps,
    required this.longestPlankSeconds,
    this.maxLunges = 0,
    this.maxJumpingJacks = 0,
    this.maxHighKnees = 0,
    this.maxMountainClimbers = 0,
  });

  final int maxSquats;
  final int maxPushUps;
  final int longestPlankSeconds;
  final int maxLunges;
  final int maxJumpingJacks;
  final int maxHighKnees;
  final int maxMountainClimbers;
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
    this.weeklyWorkoutsCount = 0,
    this.weeklyActiveSeconds = 0,
    this.weeklyReps = 0,
    this.weeklyCalories,
    this.hasEstimatedWeeklyCalories = false,
    this.monthlyWeeklyCounts = const [],
    this.streak = const StreakSummary(currentStreak: 0, bestStreak: 0),
    this.personalBests = const PersonalBests(
      maxSquats: 0,
      maxPushUps: 0,
      longestPlankSeconds: 0,
    ),
  });

  final int totalWorkouts;
  final int totalReps;
  final int totalPlankSeconds;

  /// Number of completed sessions in the last 7 days (ending today).
  final int weeklyWorkoutsCount;

  /// Total active workout seconds in the last 7 days (ending today).
  final int weeklyActiveSeconds;

  /// Total completed reps in the last 7 days (ending today).
  final int weeklyReps;

  /// Whole active minutes in the last 7 days (rounded down, min 1 when > 0s).
  int get weeklyActiveMinutes {
    if (weeklyActiveSeconds <= 0) return 0;
    final mins = weeklyActiveSeconds ~/ 60;
    return mins > 0 ? mins : 1;
  }

  /// Sum of recorded calories over the last 7 days, or `null` if none recorded.
  final double? weeklyCalories;

  /// Whether any session contributing to [weeklyCalories] used default weight.
  final bool hasEstimatedWeeklyCalories;

  /// Exactly 7 entries ordered oldest -> newest ending at today.
  final List<DailyWorkoutCount> weeklyCounts;

  /// Exactly 4 seven-day buckets ordered oldest -> newest ending at today.
  final List<WeeklyWorkoutCount> monthlyWeeklyCounts;

  /// Current and best consecutive-day streaks.
  final StreakSummary streak;

  /// Best single-session squat reps, push-up reps, and plank hold seconds.
  final PersonalBests personalBests;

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
    var weeklyWorkoutsCount = 0;
    var weeklyActiveSeconds = 0;
    var weeklyReps = 0;
    var maxSquats = 0;
    var maxPushUps = 0;
    var longestPlankSeconds = 0;
    var maxLunges = 0;
    var maxJumpingJacks = 0;
    var maxHighKnees = 0;
    var maxMountainClimbers = 0;
    var weeklyCaloriesSum = 0.0;
    var hasWeeklyCalories = false;
    var hasEstimatedWeeklyCalories = false;
    final countsByDay = <DateTime, int>{};
    final groupsMap = <DateTime, List<WorkoutSessionRecord>>{};
    final completedDates = <DateTime>[];

    for (final session in sessions) {
      totalReps += session.reps;
      totalPlankSeconds += session.plankDuration.inSeconds;

      if (!session.isCustomExercise) {
        switch (session.exercise) {
          case WorkoutExercise.squat:
            if (session.reps > maxSquats) maxSquats = session.reps;
          case WorkoutExercise.pushUp:
            if (session.reps > maxPushUps) maxPushUps = session.reps;
          case WorkoutExercise.plank:
            if (session.plankDuration.inSeconds > longestPlankSeconds) {
              longestPlankSeconds = session.plankDuration.inSeconds;
            }
          case WorkoutExercise.lunges:
            if (session.reps > maxLunges) maxLunges = session.reps;
          case WorkoutExercise.jumpingJacks:
            if (session.reps > maxJumpingJacks) maxJumpingJacks = session.reps;
          case WorkoutExercise.highKnees:
            if (session.reps > maxHighKnees) maxHighKnees = session.reps;
          case WorkoutExercise.mountainClimbers:
            if (session.reps > maxMountainClimbers) {
              maxMountainClimbers = session.reps;
            }
        }
      }

      final localEnded = session.endedAt.toLocal();
      completedDates.add(localEnded);
      final dayKey = DateTime(localEnded.year, localEnded.month, localEnded.day);
      countsByDay[dayKey] = (countsByDay[dayKey] ?? 0) + 1;
      groupsMap.putIfAbsent(dayKey, () => []).add(session);

      final inLastSevenDays = !dayKey.isBefore(weekStart) && !dayKey.isAfter(today);
      if (inLastSevenDays) {
        weeklyWorkoutsCount++;
        weeklyReps += session.reps;
        final activeSec = session.sessionDuration.inSeconds > 0
            ? session.sessionDuration.inSeconds
            : session.plankDuration.inSeconds;
        weeklyActiveSeconds += activeSec;

        final kcal = session.caloriesBurned;
        if (kcal != null) {
          weeklyCaloriesSum += kcal;
          hasWeeklyCalories = true;
          if (session.caloriesEstimated) {
            hasEstimatedWeeklyCalories = true;
          }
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

    // 4 rolling 7-day buckets ending at today (oldest -> newest).
    final monthlyWeeklyCounts = <WeeklyWorkoutCount>[];
    for (var weekOffset = 3; weekOffset >= 0; weekOffset--) {
      final end = DateTime(today.year, today.month, today.day - (weekOffset * 7));
      final start = DateTime(end.year, end.month, end.day - 6);
      var count = 0;
      for (var d = 0; d < 7; d++) {
        final day = DateTime(start.year, start.month, start.day + d);
        count += countsByDay[day] ?? 0;
      }
      monthlyWeeklyCounts.add(
        WeeklyWorkoutCount(weekStart: start, weekEnd: end, count: count),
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
      weeklyWorkoutsCount: weeklyWorkoutsCount,
      weeklyActiveSeconds: weeklyActiveSeconds,
      weeklyReps: weeklyReps,
      weeklyCalories: hasWeeklyCalories ? weeklyCaloriesSum : null,
      hasEstimatedWeeklyCalories: hasEstimatedWeeklyCalories,
      weeklyCounts: List.unmodifiable(weeklyCounts),
      monthlyWeeklyCounts: List.unmodifiable(monthlyWeeklyCounts),
      streak: StreakCalculator.calculate(completedDates, referenceDate: today),
      personalBests: PersonalBests(
        maxSquats: maxSquats,
        maxPushUps: maxPushUps,
        longestPlankSeconds: longestPlankSeconds,
        maxLunges: maxLunges,
        maxJumpingJacks: maxJumpingJacks,
        maxHighKnees: maxHighKnees,
        maxMountainClimbers: maxMountainClimbers,
      ),
      groupedByDay: List.unmodifiable(groupedByDay),
    );
  }
}
