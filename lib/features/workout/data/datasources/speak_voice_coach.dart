import 'dart:async';

import 'package:speak/speak.dart';

import '../../domain/repositories/voice_coach.dart';

/// [VoiceCoach] implementation backed by `speak` (pure Dart via JNI/FFI, no
/// Kotlin Gradle Plugin required).
///
/// Prefers `en-IN` when available on the device, falling back to `en-US`, with
/// a clear, slightly slow speech rate and latest-wins interruption semantics.
class SpeakVoiceCoach implements VoiceCoach {
  SpeakVoiceCoach({Speak? speak})
    : _speak = speak ?? Speak(audio: SpeakAudio.prompt);

  final Speak _speak;
  bool _isInitialized = false;
  bool _isDisposed = false;

  @override
  Future<void> initialize() async {
    if (_isInitialized || _isDisposed || !Speak.isSupported) return;

    try {
      final enInStatus = await _speak.availability('en-IN');
      _speak.language = enInStatus == VoiceAvailability.available
          ? 'en-IN'
          : 'en-US';
      // Slightly slower than normal (1.0) for clarity while exercising.
      _speak.rate = 0.9;
      _speak.volume = 1.0;
      _speak.pitch = 1.0;
      _isInitialized = true;
    } catch (_) {
      // Fail gracefully if the device has no TTS engine installed.
    }
  }

  @override
  Future<void> speak(String text) async {
    if (_isDisposed || !Speak.isSupported || text.trim().isEmpty) return;
    if (!_isInitialized) {
      await initialize();
    }
    if (_isDisposed) return;

    try {
      // Interrupt any active/waiting cue so stale messages never queue up.
      unawaited(
        _speak(
          text,
          queue: SpeakQueue.interrupt,
        ).catchError((_) => SpeakOutcome.interrupted),
      );
    } catch (_) {
      // Ignore transient platform TTS errors so workouts are never disrupted.
    }
  }

  @override
  Future<void> stop() async {
    if (_isDisposed || !Speak.isSupported) return;
    try {
      await _speak.stop();
    } catch (_) {
      // Ignore errors if TTS is already idle or tearing down.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    if (!Speak.isSupported) return;
    try {
      await _speak.dispose();
    } catch (_) {
      // Ignore teardown errors.
    }
  }
}
