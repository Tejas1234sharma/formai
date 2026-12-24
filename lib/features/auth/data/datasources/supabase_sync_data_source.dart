import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../profile/domain/entities/user_profile.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../domain/entities/sync_models.dart';
import '../../domain/repositories/remote_sync_data_source.dart';

/// [RemoteSyncDataSource] backed by Supabase Postgres tables (`profiles` and
/// `workout_sessions`).
class SupabaseSyncDataSource implements RemoteSyncDataSource {
  SupabaseSyncDataSource(this._client);

  final sb.SupabaseClient _client;

  @override
  Future<void> pushWorkoutSessions({
    required String userId,
    required List<SyncWorkoutSession> sessions,
  }) async {
    if (sessions.isEmpty) return;

    final payload = [
      for (final s in sessions)
        {
          'user_id': userId,
          'client_id': s.clientId,
          'exercise_type': s.storedExerciseType,
          'started_at': s.startedAt.toUtc().toIso8601String(),
          'ended_at': s.endedAt.toUtc().toIso8601String(),
          'reps': s.reps,
          'plank_duration_sec': s.plankDurationSec,
          'session_duration_sec': s.sessionDurationSec,
          'calories_burned': s.caloriesBurned,
          'calories_estimated': s.caloriesEstimated,
          'updated_at': s.updatedAt.toUtc().toIso8601String(),
        },
    ];

    await _client
        .from('workout_sessions')
        .upsert(payload, onConflict: 'user_id,client_id');
  }

  @override
  Future<List<SyncWorkoutSession>> fetchWorkoutSessions({
    required String userId,
  }) async {
    final rows = await _client
        .from('workout_sessions')
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false);

    return [
      for (final raw in rows)
        () {
          final rawType = raw['exercise_type'] as String;
          final matched = WorkoutExercise.values.where(
            (e) => e.name == rawType,
          );
          return SyncWorkoutSession(
            clientId: raw['client_id'] as String,
            exercise: matched.isNotEmpty ? matched.first : WorkoutExercise.squat,
            exerciseTypeKey: matched.isEmpty ? rawType : null,
            startedAt: DateTime.parse(raw['started_at'] as String).toLocal(),
            endedAt: DateTime.parse(raw['ended_at'] as String).toLocal(),
            reps: (raw['reps'] as num).toInt(),
            plankDurationSec: (raw['plank_duration_sec'] as num).toInt(),
            sessionDurationSec: (raw['session_duration_sec'] as num).toInt(),
            caloriesBurned: (raw['calories_burned'] as num?)?.toDouble(),
            caloriesEstimated: (raw['calories_estimated'] as bool?) ?? false,
            updatedAt: DateTime.parse(raw['updated_at'] as String).toLocal(),
            synced: true,
          );
        }(),
    ];
  }

  @override
  Future<void> upsertProfile({
    required String userId,
    required SyncUserProfile profile,
  }) async {
    await _client.from('profiles').upsert({
      'user_id': userId,
      'name': profile.name,
      'age': profile.age,
      'height_cm': profile.heightCm,
      'weight_kg': profile.weightKg,
      'fitness_goal': profile.goal.name,
      'updated_at': profile.updatedAt.toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  @override
  Future<SyncUserProfile?> fetchProfile({required String userId}) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;

    return SyncUserProfile(
      name: row['name'] as String,
      age: (row['age'] as num).toInt(),
      heightCm: (row['height_cm'] as num).toDouble(),
      weightKg: (row['weight_kg'] as num).toDouble(),
      goal: FitnessGoal.values.firstWhere(
        (g) => g.name == row['fitness_goal'],
        orElse: () => FitnessGoal.stayFit,
      ),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      synced: true,
    );
  }
}

/// No-op data source used in offline-only mode.
class NoOpRemoteSyncDataSource implements RemoteSyncDataSource {
  const NoOpRemoteSyncDataSource();

  @override
  Future<void> pushWorkoutSessions({
    required String userId,
    required List<SyncWorkoutSession> sessions,
  }) async {}

  @override
  Future<List<SyncWorkoutSession>> fetchWorkoutSessions({
    required String userId,
  }) async => const [];

  @override
  Future<void> upsertProfile({
    required String userId,
    required SyncUserProfile profile,
  }) async {}

  @override
  Future<SyncUserProfile?> fetchProfile({required String userId}) async => null;
}
