/// Route path and name constants for go_router.
abstract final class AppRoutes {
  // Auth
  static const String loginPath = '/login';
  static const String loginName = 'login';

  // Main shell tabs
  static const String workoutPath = '/workout';
  static const String workoutName = 'workout';

  static const String exerciseDetailPath = ':exercise';
  static const String exerciseDetailName = 'exerciseDetail';

  static const String schedulePath = 'schedule';
  static const String scheduleName = 'schedule';

  static const String historyPath = '/history';
  static const String historyName = 'history';

  static const String profilePath = '/profile';
  static const String profileName = 'profile';

  // Full-screen pose session
  static const String posePath = '/pose';
  static const String poseName = 'pose';
}
