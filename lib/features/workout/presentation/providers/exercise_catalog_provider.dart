import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/static_exercise_catalog.dart';
import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';

part 'exercise_catalog_provider.g.dart';

/// Exposes the available exercises shown in the Workout tab library.
@riverpod
List<ExerciseInfo> exerciseCatalog(Ref ref) {
  return kDefaultExerciseCatalog;
}

/// Looks up detailed metadata for a specific [WorkoutExercise].
@riverpod
ExerciseInfo exerciseInfo(Ref ref, WorkoutExercise exercise) {
  return ref
      .watch(exerciseCatalogProvider)
      .firstWhere((item) => item.exercise == exercise);
}
