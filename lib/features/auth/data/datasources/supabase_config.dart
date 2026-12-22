import 'package:supabase_flutter/supabase_flutter.dart';

/// Reads Supabase configuration from `--dart-define-from-file=.env` or
/// `--dart-define` environment values.
///
/// Keys are never hardcoded. When either value is empty, the app stays in
/// offline-only mode without crashing.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured || _initialized) return;
    try {
      await Supabase.initialize(url: url, publishableKey: anonKey);
      _initialized = true;
    } catch (_) {
      // Fall back to offline-only mode if initialization fails.
      _initialized = false;
    }
  }

  static SupabaseClient? get clientOrNull =>
      _initialized ? Supabase.instance.client : null;
}
