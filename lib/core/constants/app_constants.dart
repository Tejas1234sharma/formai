/// Application-wide constants.
abstract final class AppConstants {
  static const String appName = 'Kinetiq';

  // Network defaults (override via --dart-define=API_BASE_URL=...)
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.formai.app/v1',
  );
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // Secure storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
}
