import 'workout_exercise.dart';

/// Relative difficulty level for an exercise.
enum ExerciseDifficulty {
  beginner,
  intermediate,
  advanced;

  /// Human-readable label shown in cards and detail views.
  String get label => switch (this) {
    ExerciseDifficulty.beginner => 'Beginner',
    ExerciseDifficulty.intermediate => 'Intermediate',
    ExerciseDifficulty.advanced => 'Advanced',
  };
}

/// Pure-Dart metadata describing an exercise in the FormAI library.
///
/// Keeping all copy and metrics here keeps UI widgets free of hardcoded text
/// and makes adding future exercises (or syncing from Supabase) simple.
class ExerciseInfo {
  const ExerciseInfo({
    required this.exercise,
    required this.name,
    required this.tagline,
    required this.targetMuscles,
    required this.difficulty,
    required this.estimatedCaloriesPerMinute,
    required this.steps,
    required this.commonMistakes,
    required this.formChecks,
    required this.cameraTip,
  });

  final WorkoutExercise exercise;
  final String name;
  final String tagline;
  final List<String> targetMuscles;
  final ExerciseDifficulty difficulty;
  final int estimatedCaloriesPerMinute;
  final List<String> steps;
  final List<String> commonMistakes;

  /// Form checks matching what FormAI validates with the camera.
  final List<String> formChecks;

  /// Short guidance for placing the phone before starting.
  final String cameraTip;
}
