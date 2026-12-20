import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../domain/repositories/voice_coach.dart';

/// [VoiceCoach] implementation backed by `flutter_tts`.
///
/// Prefers `en-IN` when available on the device, falling back to `en-US`, with
/// a clear, slightly slow speech rate and latest-wins interruption semantics.
class FlutterTtsVoiceCoach implements VoiceCoach {
  FlutterTtsVoiceCoach({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _isInitialized = false;
  bool _isDisposed = false;

  @override
  Future<void> initialize() async {
    if (_isInitialized || _isDisposed) return;

    try {
      await _tts.awaitSpeakCompletion(false);

      if (defaultTargetPlatform == TargetPlatform.android) {
        // 0 = QUEUE_FLUSH so new cues immediately replace any previous one.
        await _tts.setQueueMode(0);
      }

      final enInAvailable = await _isLocaleAvailable('en-IN');
      await _tts.setLanguage(enInAvailable ? 'en-IN' : 'en-US');

      // Slightly slower than normal for clarity while exercising.
      await _tts.setSpeechRate(0.46);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);

      _isInitialized = true;
    } catch (_) {
      // Fail gracefully if the device has no TTS engine installed.
    }
  }

  @override
  Future<void> speak(String text) async {
    if (_isDisposed || text.trim().isEmpty) return;
    if (!_isInitialized) {
      await initialize();
    }
    if (_isDisposed) return;

    try {
      // Stop first so stale utterances never queue behind each other.
      await _tts.stop();
      await _tts.speak(text);
    } catch (_) {
      // Ignore transient platform TTS errors so workouts are never disrupted.
    }
  }

  @override
  Future<void> stop() async {
    if (_isDisposed) return;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore errors if TTS is already idle or tearing down.
    }
  }

  @override
  Future<void> dispose() async {
    if (_isDisposed) return;
    _isDisposed = true;
    try {
      await _tts.stop();
    } catch (_) {
      // Ignore teardown errors.
    }
  }

  Future<bool> _isLocaleAvailable(String locale) async {
    final result = await _tts.isLanguageAvailable(locale);
    return result == true || result == 1;
  }
}
