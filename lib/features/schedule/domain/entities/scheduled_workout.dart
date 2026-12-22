import '../../../workout/domain/entities/workout_exercise.dart';

/// Exercise options allowed in a weekly schedule slot (including Rest day).
enum ScheduledWorkoutType {
  squat,
  pushUp,
  plank,
  rest;

  bool get isRest => this == ScheduledWorkoutType.rest;

  /// Human-readable name shown on day cards and in the edit sheet.
  String get label => switch (this) {
    ScheduledWorkoutType.squat => 'Squat',
    ScheduledWorkoutType.pushUp => 'Push-up',
    ScheduledWorkoutType.plank => 'Plank',
    ScheduledWorkoutType.rest => 'Rest day',
  };

  /// Maps to [WorkoutExercise] when this slot is an active exercise.
  WorkoutExercise? toWorkoutExercise() => switch (this) {
    ScheduledWorkoutType.squat => WorkoutExercise.squat,
    ScheduledWorkoutType.pushUp => WorkoutExercise.pushUp,
    ScheduledWorkoutType.plank => WorkoutExercise.plank,
    ScheduledWorkoutType.rest => null,
  };

  /// Parses a persisted string back into [ScheduledWorkoutType].
  static ScheduledWorkoutType fromName(String raw) {
    return ScheduledWorkoutType.values.firstWhere(
      (value) => value.name == raw,
      orElse: () => ScheduledWorkoutType.rest,
    );
  }
}

/// Pure-Dart representation of one day in the weekly workout schedule.
///
/// [weekday] follows Dart's `DateTime.weekday` convention (`1` = Mon ... `7` = Sun).
class ScheduledWorkout {
  const ScheduledWorkout({
    required this.weekday,
    required this.type,
    required this.updatedAt,
    this.targetValue,
    this.reminderHour,
    this.reminderMinute,
  }) : assert(weekday >= 1 && weekday <= 7, 'weekday must be 1..7');

  final int weekday;
  final ScheduledWorkoutType type;

  /// Target reps for Squat/Push-up, or target seconds for Plank.
  final int? targetValue;

  /// Local reminder hour (`0..23`), or `null` if no reminder is set.
  final int? reminderHour;

  /// Local reminder minute (`0..59`), or `null` if no reminder is set.
  final int? reminderMinute;

  final DateTime updatedAt;

  bool get isRest => type.isRest;

  /// Maps to [WorkoutExercise] when this slot is an active exercise.
  WorkoutExercise? toWorkoutExercise() => type.toWorkoutExercise();

  bool get hasReminder =>
      !isRest && reminderHour != null && reminderMinute != null;

  /// Short target label (e.g. `"20 reps"`, `"01:00 hold"`, or empty string).
  String get formattedTarget {
    final value = targetValue;
    if (isRest || value == null || value <= 0) return '';
    if (type == ScheduledWorkoutType.plank) {
      final mm = (value ~/ 60).toString().padLeft(2, '0');
      final ss = (value % 60).toString().padLeft(2, '0');
      return '$mm:$ss hold';
    }
    return '$value ${value == 1 ? 'rep' : 'reps'}';
  }

  /// Short 12-hour reminder label (e.g. `"7:30 AM"`), or `null`.
  String? get formattedReminderTime {
    final hour = reminderHour;
    final minute = reminderMinute;
    if (!hasReminder || hour == null || minute == null) return null;
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final displayMin = minute.toString().padLeft(2, '0');
    return '$displayHour:$displayMin $period';
  }

  static const List<String> shortDayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> fullDayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static String shortNameFor(int weekday) => shortDayNames[weekday - 1];

  static String fullNameFor(int weekday) => fullDayNames[weekday - 1];
}
