import '../entities/sync_models.dart';

/// Local Drift persistence operations needed by [CloudSyncService].
abstract interface class LocalSyncStore {
  Future<List<SyncWorkoutSession>> getUnsyncedSessions();

  Future<Map<String, SyncWorkoutSession>> getAllSessionsByClientId();

  Future<String> ensureSessionClientId(int localId);

  Future<void> markSessionsSynced(List<int> localIds);

  Future<void> upsertRemoteSession(SyncWorkoutSession remote);

  Future<SyncUserProfile?> getLocalProfile();

  Future<void> markProfileSynced();

  Future<void> upsertRemoteProfile(SyncUserProfile remote);

  Future<int> getPendingCount();
}
