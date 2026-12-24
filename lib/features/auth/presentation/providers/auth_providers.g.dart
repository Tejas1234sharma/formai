// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auth_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Auth repository (falls back to offline-only when Supabase keys are missing).

@ProviderFor(authRepository)
final authRepositoryProvider = AuthRepositoryProvider._();

/// Auth repository (falls back to offline-only when Supabase keys are missing).

final class AuthRepositoryProvider
    extends $FunctionalProvider<AuthRepository, AuthRepository, AuthRepository>
    with $Provider<AuthRepository> {
  /// Auth repository (falls back to offline-only when Supabase keys are missing).
  AuthRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authRepositoryHash();

  @$internal
  @override
  $ProviderElement<AuthRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AuthRepository create(Ref ref) {
    return authRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AuthRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AuthRepository>(value),
    );
  }
}

String _$authRepositoryHash() => r'ff7308d309849659a2fc5375fe3128e0ae2e4ef3';

/// Tracks whether the user explicitly chose "Continue as Guest".

@ProviderFor(GuestMode)
final guestModeProvider = GuestModeProvider._();

/// Tracks whether the user explicitly chose "Continue as Guest".
final class GuestModeProvider extends $NotifierProvider<GuestMode, bool> {
  /// Tracks whether the user explicitly chose "Continue as Guest".
  GuestModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'guestModeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$guestModeHash();

  @$internal
  @override
  GuestMode create() => GuestMode();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$guestModeHash() => r'4cdf1793de6ca979d03e910c2513fdcbd326b89d';

/// Tracks whether the user explicitly chose "Continue as Guest".

abstract class _$GuestMode extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Live stream of the signed-in user (`null` when logged out / offline-only).

@ProviderFor(authUser)
final authUserProvider = AuthUserProvider._();

/// Live stream of the signed-in user (`null` when logged out / offline-only).

final class AuthUserProvider
    extends
        $FunctionalProvider<AsyncValue<AuthUser?>, AuthUser?, Stream<AuthUser?>>
    with $FutureModifier<AuthUser?>, $StreamProvider<AuthUser?> {
  /// Live stream of the signed-in user (`null` when logged out / offline-only).
  AuthUserProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'authUserProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$authUserHash();

  @$internal
  @override
  $StreamProviderElement<AuthUser?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<AuthUser?> create(Ref ref) {
    return authUser(ref);
  }
}

String _$authUserHash() => r'c72d6fe072a9732a806ab9d4d25533593e3e098b';

@ProviderFor(localSyncStore)
final localSyncStoreProvider = LocalSyncStoreProvider._();

final class LocalSyncStoreProvider
    extends $FunctionalProvider<LocalSyncStore, LocalSyncStore, LocalSyncStore>
    with $Provider<LocalSyncStore> {
  LocalSyncStoreProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'localSyncStoreProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$localSyncStoreHash();

  @$internal
  @override
  $ProviderElement<LocalSyncStore> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocalSyncStore create(Ref ref) {
    return localSyncStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalSyncStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalSyncStore>(value),
    );
  }
}

String _$localSyncStoreHash() => r'03929991e57903201db2b42598a69cc767c8b3d7';

@ProviderFor(remoteSyncDataSource)
final remoteSyncDataSourceProvider = RemoteSyncDataSourceProvider._();

final class RemoteSyncDataSourceProvider
    extends
        $FunctionalProvider<
          RemoteSyncDataSource,
          RemoteSyncDataSource,
          RemoteSyncDataSource
        >
    with $Provider<RemoteSyncDataSource> {
  RemoteSyncDataSourceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'remoteSyncDataSourceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$remoteSyncDataSourceHash();

  @$internal
  @override
  $ProviderElement<RemoteSyncDataSource> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RemoteSyncDataSource create(Ref ref) {
    return remoteSyncDataSource(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RemoteSyncDataSource value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RemoteSyncDataSource>(value),
    );
  }
}

String _$remoteSyncDataSourceHash() =>
    r'18cf4c9b70809a9783ce54b96ed13ff25b7c338a';

@ProviderFor(cloudSyncService)
final cloudSyncServiceProvider = CloudSyncServiceProvider._();

final class CloudSyncServiceProvider
    extends
        $FunctionalProvider<
          CloudSyncService,
          CloudSyncService,
          CloudSyncService
        >
    with $Provider<CloudSyncService> {
  CloudSyncServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'cloudSyncServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$cloudSyncServiceHash();

  @$internal
  @override
  $ProviderElement<CloudSyncService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  CloudSyncService create(Ref ref) {
    return cloudSyncService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(CloudSyncService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<CloudSyncService>(value),
    );
  }
}

String _$cloudSyncServiceHash() => r'7be4c461f16f8d6db5a27100f0e06c07d7105823';

/// Coordinates cloud sync runs and exposes a lightweight [SyncSnapshot].

@ProviderFor(SyncController)
final syncControllerProvider = SyncControllerProvider._();

/// Coordinates cloud sync runs and exposes a lightweight [SyncSnapshot].
final class SyncControllerProvider
    extends $NotifierProvider<SyncController, SyncSnapshot> {
  /// Coordinates cloud sync runs and exposes a lightweight [SyncSnapshot].
  SyncControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncControllerHash();

  @$internal
  @override
  SyncController create() => SyncController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SyncSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SyncSnapshot>(value),
    );
  }
}

String _$syncControllerHash() => r'c8315c48af61da48b95de897cc681ee14a799e63';

/// Coordinates cloud sync runs and exposes a lightweight [SyncSnapshot].

abstract class _$SyncController extends $Notifier<SyncSnapshot> {
  SyncSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SyncSnapshot, SyncSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SyncSnapshot, SyncSnapshot>,
              SyncSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
