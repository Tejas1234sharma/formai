import '../../../workout/domain/entities/workout_exercise.dart';

/// Platform-neutral record of a completed workout session.
///
/// Mirrors the local Drift table and supports both camera-tracked exercises
/// (`customExerciseId == null`) and guided timer exercises from the expanded
/// catalog without requiring a database schema migration.
class WorkoutSessionRecord {
  const WorkoutSessionRecord({
    required this.id,
    required this.exercise,
    required this.startedAt,
    required this.endedAt,
    required this.reps,
    required this.plankDuration,
    required this.sessionDuration,
    required this.synced,
    required this.updatedAt,
    this.caloriesBurned,
    this.caloriesEstimated = false,
    this.customExerciseId,
    this.customExerciseName,
  });

  final int id;
  final WorkoutExercise exercise;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Completed reps for rep-based sessions (`0` for timed holds).
  final int reps;

  /// Good-form hold time accumulated for plank / timed-hold sessions.
  final Duration plankDuration;

  /// Total wall-clock duration of the session.
  final Duration sessionDuration;

  /// Whether this session has been synced to the remote backend (Supabase).
  final bool synced;

  /// Timestamp of last modification for last-write-wins sync.
  final DateTime updatedAt;

  /// Estimated calories burned for this session (`null` for older sessions).
  final double? caloriesBurned;

  /// `true` when [caloriesBurned] used the default 70 kg weight.
  final bool caloriesEstimated;

  /// Catalog ID for non-camera timer exercises (e.g. `'lunges'`).
  final String? customExerciseId;

  /// Human-readable name for non-camera timer exercises (e.g. `'Lunges'`).
  final String? customExerciseName;

  bool get isCustomExercise => customExerciseId != null;

  bool get isPlank => !isCustomExercise && exercise == WorkoutExercise.plank;

  /// Display name shown in History cards.
  String get displayExerciseName => customExerciseName ?? exercise.label;

  /// Raw string persisted in `workout_sessions.exercise_type`.
  String get storedExerciseType => customExerciseId ?? exercise.name;
}

/// Input payload for saving a newly completed workout session.
class NewWorkoutSession {
  const NewWorkoutSession({
    required this.exercise,
    required this.startedAt,
    required this.endedAt,
    required this.reps,
    required this.plankDuration,
    required this.sessionDuration,
    this.caloriesBurned,
    this.caloriesEstimated = false,
    this.customExerciseId,
    this.customExerciseName,
  });

  final WorkoutExercise exercise;
  final DateTime startedAt;
  final DateTime endedAt;
  final int reps;
  final Duration plankDuration;
  final Duration sessionDuration;
  final double? caloriesBurned;
  final bool caloriesEstimated;
  final String? customExerciseId;
  final String? customExerciseName;

  /// Raw string persisted in `workout_sessions.exercise_type`.
  String get storedExerciseType => customExerciseId ?? exercise.name;
}
