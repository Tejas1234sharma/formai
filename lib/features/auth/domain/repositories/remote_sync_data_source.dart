import '../entities/sync_models.dart';

/// Remote persistence contract for Supabase cloud sync.
abstract interface class RemoteSyncDataSource {
  Future<void> pushWorkoutSessions({
    required String userId,
    required List<SyncWorkoutSession> sessions,
  });

  Future<List<SyncWorkoutSession>> fetchWorkoutSessions({
    required String userId,
  });

  Future<void> upsertProfile({
    required String userId,
    required SyncUserProfile profile,
  });

  Future<SyncUserProfile?> fetchProfile({required String userId});
}
