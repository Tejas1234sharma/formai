import '../../../workout/domain/entities/workout_exercise.dart';

/// Result of a MET-based calorie estimation.
class CalorieEstimate {
  const CalorieEstimate({
    required this.calories,
    required this.usedDefaultWeight,
    required this.weightKg,
    required this.durationHours,
    required this.met,
  });

  /// Estimated kilocalories burned.
  final double calories;

  /// `true` when profile weight was missing/invalid and 70 kg default was used.
  final bool usedDefaultWeight;

  /// Body weight in kilograms used for the calculation.
  final double weightKg;

  /// Duration in hours used for the calculation.
  final double durationHours;

  /// MET factor applied for the exercise.
  final double met;
}

/// Pure Dart MET-based calorie estimator.
///
/// Formula: `calories = MET * weightKg * durationHours`.
abstract final class CalorieCalculator {
  /// Default weight (kg) used when the user has not saved a profile weight.
  static const double defaultWeightKg = 70.0;

  /// Assumed duration per rep when session duration is unavailable.
  static const int secondsPerRep = 3;

  /// MET value for squats.
  static const double squatMet = 5.0;

  /// MET value for push-ups.
  static const double pushUpMet = 3.8;

  /// MET value for planks.
  static const double plankMet = 3.3;

  /// MET value for lunges.
  static const double lungesMet = 4.5;

  /// MET value for jumping jacks.
  static const double jumpingJacksMet = 8.0;

  /// MET value for high knees.
  static const double highKneesMet = 8.5;

  /// MET value for mountain climbers.
  static const double mountainClimbersMet = 8.0;

  /// Returns the MET value for [exercise].
  static double metFor(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => squatMet,
      WorkoutExercise.pushUp => pushUpMet,
      WorkoutExercise.plank => plankMet,
      WorkoutExercise.lunges => lungesMet,
      WorkoutExercise.jumpingJacks => jumpingJacksMet,
      WorkoutExercise.highKnees => highKneesMet,
      WorkoutExercise.mountainClimbers => mountainClimbersMet,
    };
  }

  /// Calculates calories burned for a workout session.
  ///
  /// - For [WorkoutExercise.plank], uses [plankDuration] if positive, otherwise
  ///   falls back to [sessionDuration].
  /// - For rep-based exercises (`squat`, `pushUp`), uses [sessionDuration] when
  ///   available and positive; otherwise estimates duration as `reps * 3s`.
  /// - When [weightKg] is `null` or not positive, falls back to
  ///   [defaultWeightKg] (`70 kg`) and sets `usedDefaultWeight = true`.
  static CalorieEstimate calculate({
    required WorkoutExercise exercise,
    double? weightKg,
    Duration? sessionDuration,
    Duration plankDuration = Duration.zero,
    int reps = 0,
  }) {
    final hasValidWeight =
        weightKg != null && weightKg.isFinite && weightKg > 0;
    final resolvedWeight = hasValidWeight ? weightKg : defaultWeightKg;

    final Duration resolvedDuration;
    if (exercise == WorkoutExercise.plank) {
      if (plankDuration > Duration.zero) {
        resolvedDuration = plankDuration;
      } else if (sessionDuration != null && sessionDuration > Duration.zero) {
        resolvedDuration = sessionDuration;
      } else {
        resolvedDuration = Duration.zero;
      }
    } else if (sessionDuration != null && sessionDuration > Duration.zero) {
      resolvedDuration = sessionDuration;
    } else if (reps > 0) {
      resolvedDuration = Duration(seconds: reps * secondsPerRep);
    } else {
      resolvedDuration = Duration.zero;
    }

    final durationHours = resolvedDuration.inMilliseconds / 3600000.0;
    final met = metFor(exercise);
    final calories = met * resolvedWeight * durationHours;

    return CalorieEstimate(
      calories: calories,
      usedDefaultWeight: !hasValidWeight,
      weightKg: resolvedWeight,
      durationHours: durationHours,
      met: met,
    );
  }

  /// Calculates calories burned using an explicit [met] value (used by guided
  /// timer exercises from the expanded catalog).
  static CalorieEstimate calculateWithMet({
    required double met,
    required Duration duration,
    double? weightKg,
  }) {
    final hasValidWeight =
        weightKg != null && weightKg.isFinite && weightKg > 0;
    final resolvedWeight = hasValidWeight ? weightKg : defaultWeightKg;
    final durationHours = duration.isNegative
        ? 0.0
        : duration.inMilliseconds / 3600000.0;
    final safeMet = (met.isFinite && met > 0) ? met : 1.0;
    final calories = safeMet * resolvedWeight * durationHours;

    return CalorieEstimate(
      calories: calories,
      usedDefaultWeight: !hasValidWeight,
      weightKg: resolvedWeight,
      durationHours: durationHours,
      met: safeMet,
    );
  }

  /// Formats a nullable calorie value for UI display (`"-"` when unavailable).
  static String format(double? calories, {bool estimated = false}) {
    if (calories == null || !calories.isFinite) {
      return '-';
    }
    final prefix = estimated ? '~' : '';
    final number = (calories > 0 && calories < 10)
        ? calories.toStringAsFixed(1)
        : '${calories.round()}';
    return '$prefix$number kcal';
  }
}
