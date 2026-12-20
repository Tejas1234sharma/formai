// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'voice_coaching_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Injectable [VoiceCoach] provider (override with a fake in tests).

@ProviderFor(voiceCoach)
final voiceCoachProvider = VoiceCoachProvider._();

/// Injectable [VoiceCoach] provider (override with a fake in tests).

final class VoiceCoachProvider
    extends $FunctionalProvider<VoiceCoach, VoiceCoach, VoiceCoach>
    with $Provider<VoiceCoach> {
  /// Injectable [VoiceCoach] provider (override with a fake in tests).
  VoiceCoachProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceCoachProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceCoachHash();

  @$internal
  @override
  $ProviderElement<VoiceCoach> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  VoiceCoach create(Ref ref) {
    return voiceCoach(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(VoiceCoach value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<VoiceCoach>(value),
    );
  }
}

String _$voiceCoachHash() => r'223a0b8d25c882850c2add6a68e2f6ed2c33435a';

/// Manages voice coaching mute state (default unmuted) and enforces speaking
/// rules through [VoiceCoachingPolicy].

@ProviderFor(VoiceCoachingController)
final voiceCoachingControllerProvider = VoiceCoachingControllerProvider._();

/// Manages voice coaching mute state (default unmuted) and enforces speaking
/// rules through [VoiceCoachingPolicy].
final class VoiceCoachingControllerProvider
    extends $NotifierProvider<VoiceCoachingController, bool> {
  /// Manages voice coaching mute state (default unmuted) and enforces speaking
  /// rules through [VoiceCoachingPolicy].
  VoiceCoachingControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'voiceCoachingControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$voiceCoachingControllerHash();

  @$internal
  @override
  VoiceCoachingController create() => VoiceCoachingController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$voiceCoachingControllerHash() =>
    r'a765594fce4ca6a7aa3d02bd6b56f89c94cb33bc';

/// Manages voice coaching mute state (default unmuted) and enforces speaking
/// rules through [VoiceCoachingPolicy].

abstract class _$VoiceCoachingController extends $Notifier<bool> {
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
