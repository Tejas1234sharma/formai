// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'logger.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Provides a shared [Logger] instance across the app.

@ProviderFor(appLogger)
final appLoggerProvider = AppLoggerProvider._();

/// Provides a shared [Logger] instance across the app.

final class AppLoggerProvider
    extends $FunctionalProvider<Logger, Logger, Logger>
    with $Provider<Logger> {
  /// Provides a shared [Logger] instance across the app.
  AppLoggerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLoggerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLoggerHash();

  @$internal
  @override
  $ProviderElement<Logger> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  Logger create(Ref ref) {
    return appLogger(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Logger value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Logger>(value),
    );
  }
}

String _$appLoggerHash() => r'0bb34f8cf2998cc110c72a6e2c571da6758a0d8e';
