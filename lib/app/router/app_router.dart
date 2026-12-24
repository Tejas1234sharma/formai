import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/widgets/scaffold_with_nav_bar.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/pose/presentation/screens/camera_preview_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/schedule/presentation/screens/schedule_screen.dart';
import '../../features/workout/domain/entities/workout_exercise.dart';
import '../../features/workout/presentation/screens/exercise_detail_screen.dart';
import '../../features/workout/presentation/screens/workout_home_screen.dart';
import '../../features/workout/presentation/screens/workouts_library_screen.dart';
import 'app_routes.dart';

part 'app_router.g.dart';

/// Provides the application [GoRouter] instance.
///
/// Launches on [SplashScreen], then routes to Home (signed-in/guest) or Login.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.splashPath,
    routes: [
      GoRoute(
        path: AppRoutes.splashPath,
        name: AppRoutes.splashName,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: AppRoutes.posePath,
        name: AppRoutes.poseName,
        builder: (context, state) => const CameraPreviewScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return ScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // 0: Home
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.workoutPath,
                name: AppRoutes.workoutName,
                builder: (context, state) => const WorkoutHomeScreen(),
                routes: [
                  GoRoute(
                    path: AppRoutes.schedulePath,
                    name: AppRoutes.scheduleName,
                    builder: (context, state) => const ScheduleScreen(),
                  ),
                  GoRoute(
                    path: AppRoutes.exerciseDetailPath,
                    name: AppRoutes.exerciseDetailName,
                    builder: (context, state) {
                      final name = state.pathParameters['exercise'];
                      final exercise = WorkoutExercise.values.firstWhere(
                        (item) => item.name == name,
                        orElse: () => WorkoutExercise.squat,
                      );
                      return ExerciseDetailScreen(exercise: exercise);
                    },
                  ),
                ],
              ),
            ],
          ),
          // 1: Workouts (Exercise Library)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.workoutsLibraryPath,
                name: AppRoutes.workoutsLibraryName,
                builder: (context, state) => const WorkoutsLibraryScreen(),
              ),
            ],
          ),
          // 2: Progress (History)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.historyPath,
                name: AppRoutes.historyName,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          // 3: Profile
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profilePath,
                name: AppRoutes.profileName,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
