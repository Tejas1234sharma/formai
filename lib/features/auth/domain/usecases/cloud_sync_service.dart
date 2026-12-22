import '../entities/auth_user.dart';
import '../entities/sync_models.dart';
import '../repositories/local_sync_store.dart';
import '../repositories/remote_sync_data_source.dart';

/// Pure Dart offline-first cloud sync coordinator using last-write-wins by
/// `updatedAt`.
///
/// Failures are caught and converted into [SyncSnapshot] so the app never
/// crashes or blocks offline usage.
class CloudSyncService {
  CloudSyncService({
    required this._localStore,
    required this._remoteSource,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final LocalSyncStore _localStore;
  final RemoteSyncDataSource _remoteSource;
  final DateTime Function() _now;

  Future<SyncSnapshot> sync({required AuthUser? user}) async {
    final initialPending = await _localStore.getPendingCount();

    if (user == null) {
      return SyncSnapshot(
        status: SyncStatus.offline,
        pendingCount: initialPending,
      );
    }

    try {
      // 1. Push unsynced local workout sessions.
      final unsyncedSessions = await _localStore.getUnsyncedSessions();
      if (unsyncedSessions.isNotEmpty) {
        final readyToPush = <SyncWorkoutSession>[];
        final localIds = <int>[];

        for (final session in unsyncedSessions) {
          final localId = session.localId;
          final clientId =
              session.clientId.isNotEmpty || localId == null
                  ? session.clientId
                  : await _localStore.ensureSessionClientId(localId);

          readyToPush.add(
            SyncWorkoutSession(
              localId: localId,
              clientId: clientId,
              exercise: session.exercise,
              startedAt: session.startedAt.toUtc(),
              endedAt: session.endedAt.toUtc(),
              reps: session.reps,
              plankDurationSec: session.plankDurationSec,
              sessionDurationSec: session.sessionDurationSec,
              caloriesBurned: session.caloriesBurned,
              caloriesEstimated: session.caloriesEstimated,
              updatedAt: session.updatedAt.toUtc(),
              synced: false,
            ),
          );
          if (localId != null) {
            localIds.add(localId);
          }
        }

        await _remoteSource.pushWorkoutSessions(
          userId: user.id,
          sessions: readyToPush,
        );
        await _localStore.markSessionsSynced(localIds);
      }

      // 2. Pull remote workout sessions and apply last-write-wins by updatedAt.
      final remoteSessions = await _remoteSource.fetchWorkoutSessions(
        userId: user.id,
      );
      final localByClientId = await _localStore.getAllSessionsByClientId();

      for (final remote in remoteSessions) {
        final local = localByClientId[remote.clientId];
        if (local == null ||
            remote.updatedAt.toUtc().isAfter(local.updatedAt.toUtc())) {
          await _localStore.upsertRemoteSession(remote);
        }
      }

      // 3. Sync profile with last-write-wins by updatedAt.
      final localProfile = await _localStore.getLocalProfile();
      final remoteProfile = await _remoteSource.fetchProfile(userId: user.id);

      if (localProfile == null && remoteProfile != null) {
        await _localStore.upsertRemoteProfile(remoteProfile);
      } else if (localProfile != null && remoteProfile == null) {
        if (!localProfile.synced) {
          await _remoteSource.upsertProfile(
            userId: user.id,
            profile: localProfile,
          );
          await _localStore.markProfileSynced();
        }
      } else if (localProfile != null && remoteProfile != null) {
        final remoteIsNewer = remoteProfile.updatedAt.toUtc().isAfter(
          localProfile.updatedAt.toUtc(),
        );
        if (remoteIsNewer) {
          await _localStore.upsertRemoteProfile(remoteProfile);
        } else if (!localProfile.synced) {
          await _remoteSource.upsertProfile(
            userId: user.id,
            profile: localProfile,
          );
          await _localStore.markProfileSynced();
        }
      }

      final remainingPending = await _localStore.getPendingCount();
      return SyncSnapshot(
        status: remainingPending == 0 ? SyncStatus.synced : SyncStatus.pending,
        pendingCount: remainingPending,
        lastSyncedAt: _now(),
      );
    } catch (_) {
      final remainingPending = await _localStore.getPendingCount();
      return SyncSnapshot(
        status: remainingPending > 0 ? SyncStatus.pending : SyncStatus.offline,
        pendingCount: remainingPending,
        errorMessage: 'Sync unavailable right now. Changes stay saved on this device.',
      );
    }
  }
}
