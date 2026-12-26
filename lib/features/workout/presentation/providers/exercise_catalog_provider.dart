import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/static_exercise_catalog.dart';
import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';

part 'exercise_catalog_provider.g.dart';

/// Exposes the available exercises shown in the Workout tab library.
@riverpod
List<ExerciseInfo> exerciseCatalog(Ref ref) {
  return [for (final item in kDefaultExerciseCatalog) resolveExerciseVideo(item)];
}

/// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].
@riverpod
ExerciseInfo exerciseInfo(Ref ref, WorkoutExercise exercise) {
  return ref
      .watch(exerciseCatalogProvider)
      .firstWhere((item) => item.exercise == exercise);
}

/// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.
@riverpod
ExerciseInfo exerciseInfoByKey(Ref ref, String key) {
  return ref.watch(exerciseCatalogProvider).firstWhere(
    (item) => item.id == key || item.exercise?.name == key,
    orElse: () => resolveExerciseVideo(kDefaultExerciseCatalog.first),
  );
}
