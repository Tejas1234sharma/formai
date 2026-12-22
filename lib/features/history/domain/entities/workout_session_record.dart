import '../../../workout/domain/entities/workout_exercise.dart';

/// Platform-neutral record of a completed workout session.
///
/// Mirrors the local Drift table and is shaped cleanly for future Supabase sync
/// (`synced` and `updatedAt` fields).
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
  });

  final int id;
  final WorkoutExercise exercise;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Completed reps for squat or push-up sessions (`0` for plank).
  final int reps;

  /// Good-form hold time accumulated for plank sessions (`Duration.zero` otherwise).
  final Duration plankDuration;

  /// Total wall-clock duration of the session.
  final Duration sessionDuration;

  /// Whether this session has been synced to the remote backend (Supabase later).
  final bool synced;

  /// Timestamp of last modification for last-write-wins sync.
  final DateTime updatedAt;

  /// Estimated calories burned for this session (`null` for older sessions).
  final double? caloriesBurned;

  /// `true` when [caloriesBurned] used the default 70 kg weight.
  final bool caloriesEstimated;

  bool get isPlank => exercise == WorkoutExercise.plank;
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
  });

  final WorkoutExercise exercise;
  final DateTime startedAt;
  final DateTime endedAt;
  final int reps;
  final Duration plankDuration;
  final Duration sessionDuration;
  final double? caloriesBurned;
  final bool caloriesEstimated;
}
