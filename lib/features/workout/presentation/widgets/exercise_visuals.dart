import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';

/// Shared icon and badge color helpers for exercises (no copyrighted media).
abstract final class ExerciseVisuals {
  static IconData iconFor(WorkoutExercise exercise) {
    return switch (exercise) {
      WorkoutExercise.squat => Icons.accessibility_new,
      WorkoutExercise.pushUp => Icons.fitness_center,
      WorkoutExercise.plank => Icons.timer_outlined,
      WorkoutExercise.lunges => Icons.directions_walk,
      WorkoutExercise.jumpingJacks => Icons.bolt_rounded,
      WorkoutExercise.highKnees => Icons.directions_run_rounded,
      WorkoutExercise.mountainClimbers => Icons.terrain_rounded,
    };
  }

  static IconData iconForCategory(ExerciseCategory category) {
    return switch (category) {
      ExerciseCategory.chest => Icons.fitness_center_rounded,
      ExerciseCategory.legs => Icons.directions_run_rounded,
      ExerciseCategory.core => Icons.self_improvement_rounded,
      ExerciseCategory.arms => Icons.sports_martial_arts_rounded,
      ExerciseCategory.cardio => Icons.bolt_rounded,
      ExerciseCategory.stretching => Icons.spa_outlined,
    };
  }

  static IconData iconForInfo(ExerciseInfo info) {
    final tracked = info.exercise;
    if (tracked != null) return iconFor(tracked);
    return iconForCategory(info.category);
  }

  static Color difficultyColor(
    ExerciseDifficulty difficulty,
    ColorScheme colorScheme,
  ) {
    return switch (difficulty) {
      ExerciseDifficulty.beginner => AppColors.success,
      ExerciseDifficulty.intermediate => AppColors.warning,
      ExerciseDifficulty.advanced => colorScheme.error,
    };
  }
}
