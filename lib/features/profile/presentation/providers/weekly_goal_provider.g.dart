// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'weekly_goal_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Persists the user's weekly workout target (defaults to 5).

@ProviderFor(WeeklyGoalController)
final weeklyGoalControllerProvider = WeeklyGoalControllerProvider._();

/// Persists the user's weekly workout target (defaults to 5).
final class WeeklyGoalControllerProvider
    extends $NotifierProvider<WeeklyGoalController, int> {
  /// Persists the user's weekly workout target (defaults to 5).
  WeeklyGoalControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'weeklyGoalControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$weeklyGoalControllerHash();

  @$internal
  @override
  WeeklyGoalController create() => WeeklyGoalController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$weeklyGoalControllerHash() =>
    r'7e9b8415c4ea64c5d62910f0dc087f6eadd79a19';

/// Persists the user's weekly workout target (defaults to 5).

abstract class _$WeeklyGoalController extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
