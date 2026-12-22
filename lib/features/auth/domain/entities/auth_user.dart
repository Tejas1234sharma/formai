/// Authenticated user identity (platform-neutral, pure Dart).
class AuthUser {
  const AuthUser({required this.id, required this.email});

  final String id;
  final String email;
}

/// User-facing authentication error.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// High-level cloud sync state displayed on the Profile tab.
enum SyncStatus {
  synced('Synced'),
  pending('Pending'),
  offline('Offline');

  const SyncStatus(this.label);

  final String label;
}

/// Snapshot of the latest sync state.
class SyncSnapshot {
  const SyncSnapshot({
    required this.status,
    this.pendingCount = 0,
    this.lastSyncedAt,
    this.errorMessage,
    this.isSyncing = false,
  });

  final SyncStatus status;
  final int pendingCount;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final bool isSyncing;
}
