import 'package:drift/drift.dart';

import '../../../history/data/datasources/app_database.dart' as db;
import '../../../history/data/repositories/drift_workout_history_repository.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../domain/entities/sync_models.dart';
import '../../domain/repositories/local_sync_store.dart';

/// Drift-backed implementation of [LocalSyncStore].
class DriftLocalSyncStore implements LocalSyncStore {
  DriftLocalSyncStore(this._database);

  static const int _profileId = 1;

  final db.AppDatabase _database;

  @override
  Future<List<SyncWorkoutSession>> getUnsyncedSessions() async {
    final rows =
        await (_database.select(_database.workoutSessions)
              ..where((row) => row.synced.equals(false)))
            .get();
    return [for (final row in rows) _mapSession(row)];
  }

  @override
  Future<Map<String, SyncWorkoutSession>> getAllSessionsByClientId() async {
    final rows = await _database.select(_database.workoutSessions).get();
    final map = <String, SyncWorkoutSession>{};
    for (final row in rows) {
      final clientId = row.clientId;
      if (clientId != null && clientId.isNotEmpty) {
        map[clientId] = _mapSession(row);
      }
    }
    return map;
  }

  @override
  Future<String> ensureSessionClientId(int localId) async {
    final generated = DriftWorkoutHistoryRepository.generateClientId();
    await (_database.update(_database.workoutSessions)
          ..where((row) => row.id.equals(localId)))
        .write(db.WorkoutSessionsCompanion(clientId: Value(generated)));
    return generated;
  }

  @override
  Future<void> markSessionsSynced(List<int> localIds) async {
    if (localIds.isEmpty) return;
    await (_database.update(_database.workoutSessions)
          ..where((row) => row.id.isIn(localIds)))
        .write(const db.WorkoutSessionsCompanion(synced: Value(true)));
  }

  @override
  Future<void> upsertRemoteSession(SyncWorkoutSession remote) async {
    final existing =
        await (_database.select(_database.workoutSessions)
              ..where((row) => row.clientId.equals(remote.clientId)))
            .getSingleOrNull();

    if (existing == null) {
      await _database
          .into(_database.workoutSessions)
          .insert(
            db.WorkoutSessionsCompanion.insert(
              exerciseType: remote.storedExerciseType,
              startedAt: remote.startedAt.toLocal(),
              endedAt: remote.endedAt.toLocal(),
              reps: Value(remote.reps),
              plankDurationSec: Value(remote.plankDurationSec),
              sessionDurationSec: remote.sessionDurationSec,
              caloriesBurned: Value(remote.caloriesBurned),
              caloriesEstimated: Value(remote.caloriesEstimated),
              clientId: Value(remote.clientId),
              synced: const Value(true),
              updatedAt: remote.updatedAt.toLocal(),
            ),
          );
    } else {
      await (_database.update(_database.workoutSessions)
            ..where((row) => row.id.equals(existing.id)))
          .write(
            db.WorkoutSessionsCompanion(
              exerciseType: Value(remote.storedExerciseType),
              startedAt: Value(remote.startedAt.toLocal()),
              endedAt: Value(remote.endedAt.toLocal()),
              reps: Value(remote.reps),
              plankDurationSec: Value(remote.plankDurationSec),
              sessionDurationSec: Value(remote.sessionDurationSec),
              caloriesBurned: Value(remote.caloriesBurned),
              caloriesEstimated: Value(remote.caloriesEstimated),
              synced: const Value(true),
              updatedAt: Value(remote.updatedAt.toLocal()),
            ),
          );
    }
  }

  @override
  Future<SyncUserProfile?> getLocalProfile() async {
    final row =
        await (_database.select(_database.userProfiles)
              ..where((row) => row.id.equals(_profileId)))
            .getSingleOrNull();
    if (row == null) return null;

    return SyncUserProfile(
      name: row.name,
      age: row.age,
      heightCm: row.heightCm,
      weightKg: row.weightKg,
      goal: FitnessGoal.values.firstWhere(
        (g) => g.name == row.fitnessGoal,
        orElse: () => FitnessGoal.stayFit,
      ),
      updatedAt: row.updatedAt,
      synced: row.synced,
    );
  }

  @override
  Future<void> markProfileSynced() async {
    await (_database.update(_database.userProfiles)
          ..where((row) => row.id.equals(_profileId)))
        .write(const db.UserProfilesCompanion(synced: Value(true)));
  }

  @override
  Future<void> upsertRemoteProfile(SyncUserProfile remote) async {
    await _database
        .into(_database.userProfiles)
        .insertOnConflictUpdate(
          db.UserProfilesCompanion.insert(
            id: const Value(_profileId),
            name: remote.name,
            age: remote.age,
            heightCm: remote.heightCm,
            weightKg: remote.weightKg,
            fitnessGoal: remote.goal.name,
            synced: const Value(true),
            updatedAt: remote.updatedAt.toLocal(),
          ),
        );
  }

  @override
  Future<int> getPendingCount() async {
    final unsyncedSessions =
        await (_database.select(_database.workoutSessions)
              ..where((row) => row.synced.equals(false)))
            .get();
    final unsyncedProfile =
        await (_database.select(_database.userProfiles)
              ..where((row) => row.id.equals(_profileId) & row.synced.equals(false)))
            .getSingleOrNull();
    return unsyncedSessions.length + (unsyncedProfile == null ? 0 : 1);
  }

  SyncWorkoutSession _mapSession(db.WorkoutSession row) {
    final matched = WorkoutExercise.values.where(
      (e) => e.name == row.exerciseType,
    );
    return SyncWorkoutSession(
      localId: row.id,
      clientId: row.clientId ?? '',
      exercise: matched.isNotEmpty ? matched.first : WorkoutExercise.squat,
      exerciseTypeKey: matched.isEmpty ? row.exerciseType : null,
      startedAt: row.startedAt,
      endedAt: row.endedAt,
      reps: row.reps,
      plankDurationSec: row.plankDurationSec,
      sessionDurationSec: row.sessionDurationSec,
      caloriesBurned: row.caloriesBurned,
      caloriesEstimated: row.caloriesEstimated,
      updatedAt: row.updatedAt,
      synced: row.synced,
    );
  }
}
