// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'exercise_catalog_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Exposes the available exercises shown in the Workout tab library.

@ProviderFor(exerciseCatalog)
final exerciseCatalogProvider = ExerciseCatalogProvider._();

/// Exposes the available exercises shown in the Workout tab library.

final class ExerciseCatalogProvider
    extends
        $FunctionalProvider<
          List<ExerciseInfo>,
          List<ExerciseInfo>,
          List<ExerciseInfo>
        >
    with $Provider<List<ExerciseInfo>> {
  /// Exposes the available exercises shown in the Workout tab library.
  ExerciseCatalogProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'exerciseCatalogProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$exerciseCatalogHash();

  @$internal
  @override
  $ProviderElement<List<ExerciseInfo>> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<ExerciseInfo> create(Ref ref) {
    return exerciseCatalog(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<ExerciseInfo> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<ExerciseInfo>>(value),
    );
  }
}

String _$exerciseCatalogHash() => r'c2f4165f02569faa3fc927a4eea046489ab6fd3c';

/// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].

@ProviderFor(exerciseInfo)
final exerciseInfoProvider = ExerciseInfoFamily._();

/// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].

final class ExerciseInfoProvider
    extends $FunctionalProvider<ExerciseInfo, ExerciseInfo, ExerciseInfo>
    with $Provider<ExerciseInfo> {
  /// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].
  ExerciseInfoProvider._({
    required ExerciseInfoFamily super.from,
    required WorkoutExercise super.argument,
  }) : super(
         retry: null,
         name: r'exerciseInfoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$exerciseInfoHash();

  @override
  String toString() {
    return r'exerciseInfoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ExerciseInfo> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExerciseInfo create(Ref ref) {
    final argument = this.argument as WorkoutExercise;
    return exerciseInfo(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExerciseInfo value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExerciseInfo>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExerciseInfoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$exerciseInfoHash() => r'f9e2dd19ebd39bed3d5e3aa485c7d56ffdc7f439';

/// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].

final class ExerciseInfoFamily extends $Family
    with $FunctionalFamilyOverride<ExerciseInfo, WorkoutExercise> {
  ExerciseInfoFamily._()
    : super(
        retry: null,
        name: r'exerciseInfoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Looks up detailed metadata for a specific live-tracked [WorkoutExercise].

  ExerciseInfoProvider call(WorkoutExercise exercise) =>
      ExerciseInfoProvider._(argument: exercise, from: this);

  @override
  String toString() => r'exerciseInfoProvider';
}

/// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.

@ProviderFor(exerciseInfoByKey)
final exerciseInfoByKeyProvider = ExerciseInfoByKeyFamily._();

/// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.

final class ExerciseInfoByKeyProvider
    extends $FunctionalProvider<ExerciseInfo, ExerciseInfo, ExerciseInfo>
    with $Provider<ExerciseInfo> {
  /// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.
  ExerciseInfoByKeyProvider._({
    required ExerciseInfoByKeyFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'exerciseInfoByKeyProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$exerciseInfoByKeyHash();

  @override
  String toString() {
    return r'exerciseInfoByKeyProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<ExerciseInfo> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ExerciseInfo create(Ref ref) {
    final argument = this.argument as String;
    return exerciseInfoByKey(ref, argument);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ExerciseInfo value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ExerciseInfo>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ExerciseInfoByKeyProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$exerciseInfoByKeyHash() => r'ec28306c1a9cd9a0ff45c074ea14ef6404b0075a';

/// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.

final class ExerciseInfoByKeyFamily extends $Family
    with $FunctionalFamilyOverride<ExerciseInfo, String> {
  ExerciseInfoByKeyFamily._()
    : super(
        retry: null,
        name: r'exerciseInfoByKeyProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Looks up detailed metadata for any catalog exercise by `id` or enum `name`.

  ExerciseInfoByKeyProvider call(String key) =>
      ExerciseInfoByKeyProvider._(argument: key, from: this);

  @override
  String toString() => r'exerciseInfoByKeyProvider';
}
