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
    };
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
