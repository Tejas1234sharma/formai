import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/presentation/providers/history_providers.dart';
import '../../data/datasources/supabase_config.dart';
import '../../data/datasources/supabase_sync_data_source.dart';
import '../../data/repositories/drift_local_sync_store.dart';
import '../../data/repositories/supabase_auth_repository.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/local_sync_store.dart';
import '../../domain/repositories/remote_sync_data_source.dart';
import '../../domain/usecases/cloud_sync_service.dart';

part 'auth_providers.g.dart';

/// Auth repository (falls back to offline-only when Supabase keys are missing).
@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  final client = SupabaseConfig.clientOrNull;
  if (client == null) {
    return const OfflineAuthRepository();
  }
  return SupabaseAuthRepository(client);
}

/// Tracks whether the user explicitly chose "Continue as Guest".
@Riverpod(keepAlive: true)
class GuestMode extends _$GuestMode {
  @override
  bool build() => false;

  void enterGuestMode() => state = true;

  void exitGuestMode() => state = false;
}

/// Live stream of the signed-in user (`null` when logged out / offline-only).
@riverpod
Stream<AuthUser?> authUser(Ref ref) async* {
  final repo = ref.watch(authRepositoryProvider);
  yield repo.currentUser;
  yield* repo.authStateChanges();
}

@Riverpod(keepAlive: true)
LocalSyncStore localSyncStore(Ref ref) {
  return DriftLocalSyncStore(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
RemoteSyncDataSource remoteSyncDataSource(Ref ref) {
  final client = SupabaseConfig.clientOrNull;
  if (client == null) {
    return const NoOpRemoteSyncDataSource();
  }
  return SupabaseSyncDataSource(client);
}

@Riverpod(keepAlive: true)
CloudSyncService cloudSyncService(Ref ref) {
  return CloudSyncService(
    localStore: ref.watch(localSyncStoreProvider),
    remoteSource: ref.watch(remoteSyncDataSourceProvider),
  );
}

/// Coordinates cloud sync runs and exposes a lightweight [SyncSnapshot].
@Riverpod(keepAlive: true)
class SyncController extends _$SyncController {
  bool _running = false;

  @override
  SyncSnapshot build() {
    return const SyncSnapshot(status: SyncStatus.offline);
  }

  Future<void> syncNow() async {
    if (_running) return;
    _running = true;

    final authRepo = ref.read(authRepositoryProvider);
    final user = authRepo.isConfigured ? authRepo.currentUser : null;
    if (user == null) {
      state = const SyncSnapshot(status: SyncStatus.offline);
      _running = false;
      return;
    }

    final syncService = ref.read(cloudSyncServiceProvider);

    state = SyncSnapshot(
      status: state.status,
      pendingCount: state.pendingCount,
      lastSyncedAt: state.lastSyncedAt,
      isSyncing: true,
    );

    try {
      final result = await syncService.sync(user: user);
      if (ref.mounted) {
        state = result;
      }
    } finally {
      _running = false;
    }
  }
}
