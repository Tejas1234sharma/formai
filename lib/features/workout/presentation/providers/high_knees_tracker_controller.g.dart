// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'high_knees_tracker_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Connects live [PoseDetectionResult] frames to [HighKneesFormChecker],
/// [HighKneesSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [HighKneesRepCounter].

@ProviderFor(HighKneesTrackerController)
final highKneesTrackerControllerProvider =
    HighKneesTrackerControllerProvider._();

/// Connects live [PoseDetectionResult] frames to [HighKneesFormChecker],
/// [HighKneesSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [HighKneesRepCounter].
final class HighKneesTrackerControllerProvider
    extends $NotifierProvider<HighKneesTrackerController, HighKneesSnapshot> {
  /// Connects live [PoseDetectionResult] frames to [HighKneesFormChecker],
  /// [HighKneesSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
  /// [HighKneesRepCounter].
  HighKneesTrackerControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'highKneesTrackerControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$highKneesTrackerControllerHash();

  @$internal
  @override
  HighKneesTrackerController create() => HighKneesTrackerController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HighKneesSnapshot value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HighKneesSnapshot>(value),
    );
  }
}

String _$highKneesTrackerControllerHash() =>
    r'0000000000000000000000000000000000000000';

/// Connects live [PoseDetectionResult] frames to [HighKneesFormChecker],
/// [HighKneesSetupFlow], per-leg [AdaptiveAngleSmoother]s, and
/// [HighKneesRepCounter].

abstract class _$HighKneesTrackerController
    extends $Notifier<HighKneesSnapshot> {
  HighKneesSnapshot build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<HighKneesSnapshot, HighKneesSnapshot>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<HighKneesSnapshot, HighKneesSnapshot>,
              HighKneesSnapshot,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
