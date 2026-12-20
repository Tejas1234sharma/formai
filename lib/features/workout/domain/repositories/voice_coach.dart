/// Abstraction over platform text-to-speech so coaching logic stays testable
/// without invoking native TTS channels.
abstract interface class VoiceCoach {
  /// Initializes the TTS engine (language, speech rate, queue behavior).
  Future<void> initialize();

  /// Speaks [text] immediately, interrupting any previous utterance so
  /// messages never queue up.
  Future<void> speak(String text);

  /// Stops any active utterance immediately.
  Future<void> stop();

  /// Releases underlying TTS resources.
  Future<void> dispose();
}
