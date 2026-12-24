import '../../../profile/domain/entities/user_profile.dart';
import '../../../workout/domain/entities/workout_exercise.dart';

/// Platform-neutral workout session payload transferred during cloud sync.
class SyncWorkoutSession {
  const SyncWorkoutSession({
    this.localId,
    required this.clientId,
    required this.exercise,
    required this.startedAt,
    required this.endedAt,
    required this.reps,
    required this.plankDurationSec,
    required this.sessionDurationSec,
    required this.updatedAt,
    this.caloriesBurned,
    this.caloriesEstimated = false,
    this.synced = false,
    this.exerciseTypeKey,
  });

  final int? localId;
  final String clientId;
  final WorkoutExercise exercise;
  final DateTime startedAt;
  final DateTime endedAt;
  final int reps;
  final int plankDurationSec;
  final int sessionDurationSec;
  final double? caloriesBurned;
  final bool caloriesEstimated;
  final DateTime updatedAt;
  final bool synced;

  /// Exact `exercise_type` string preserving non-camera timer exercise IDs.
  final String? exerciseTypeKey;

  String get storedExerciseType => exerciseTypeKey ?? exercise.name;
}

/// Platform-neutral profile payload transferred during cloud sync.
class SyncUserProfile {
  const SyncUserProfile({
    required this.name,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.updatedAt,
    this.synced = false,
  });

  final String name;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final DateTime updatedAt;
  final bool synced;
}
