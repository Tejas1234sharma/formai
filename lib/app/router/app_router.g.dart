// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides the application [GoRouter] instance.
///
/// Launches on [SplashScreen], then morphs to Login (or gracefully fades to
/// Home when signed in/guest). Intercepts Supabase OAuth callback deep links
/// so `go_router` never throws `GoException: no routes for location`.

@ProviderFor(appRouter)
final appRouterProvider = AppRouterProvider._();

/// Provides the application [GoRouter] instance.
///
/// Launches on [SplashScreen], then morphs to Login (or gracefully fades to
/// Home when signed in/guest). Intercepts Supabase OAuth callback deep links
/// so `go_router` never throws `GoException: no routes for location`.

final class AppRouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Provides the application [GoRouter] instance.
  ///
  /// Launches on [SplashScreen], then morphs to Login (or gracefully fades to
  /// Home when signed in/guest). Intercepts Supabase OAuth callback deep links
  /// so `go_router` never throws `GoException: no routes for location`.
  AppRouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appRouterProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appRouterHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return appRouter(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$appRouterHash() => r'd47322c89c2fdb6e93f7b6bd46cdc52d0cb1bdfa';
