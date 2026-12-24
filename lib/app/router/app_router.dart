import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/widgets/motion.dart';
import '../../core/widgets/scaffold_with_nav_bar.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/oauth_callback_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/pose/presentation/screens/camera_preview_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/schedule/presentation/screens/schedule_screen.dart';
import '../../features/workout/data/datasources/static_exercise_catalog.dart';
import '../../features/workout/presentation/screens/exercise_detail_screen.dart';
import '../../features/workout/presentation/screens/guided_exercise_timer_screen.dart';
import '../../features/workout/presentation/screens/workout_home_screen.dart';
import '../../features/workout/presentation/screens/workouts_library_screen.dart';
import 'app_routes.dart';

part 'app_router.g.dart';

/// Returns `true` when [uri] represents a Supabase OAuth deep-link callback
/// such as `io.formai.app://login-callback/?code=...`.
bool isOAuthCallbackUri(Uri uri) {
  final isCustomSchemeCallback =
      uri.scheme == 'io.formai.app' && uri.host == 'login-callback';
  final isCallbackPath =
      uri.path == AppRoutes.loginCallbackPath ||
      uri.path == '${AppRoutes.loginCallbackPath}/';
  final hasOAuthCodeOnRoot =
      uri.queryParameters.containsKey('code') &&
      (uri.path.isEmpty || uri.path == '/');
  return isCustomSchemeCallback || isCallbackPath || hasOAuthCodeOnRoot;
}

/// Calm cross-fade transition allowing Hero logo/name morphs from Splash.
CustomTransitionPage<void> _morphPage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: KinetiqMotion.morphDuration,
    reverseTransitionDuration: KinetiqMotion.tabDuration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: KinetiqMotion.curve,
        reverseCurve: KinetiqMotion.reverseCurve,
      );
      return FadeTransition(opacity: curved, child: child);
    },
  );
}

/// Smooth right-to-left slide + fade transition for pushed detail routes.
CustomTransitionPage<void> _slideFadePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: KinetiqMotion.pageDuration,
    reverseTransitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: KinetiqMotion.curve,
        reverseCurve: KinetiqMotion.reverseCurve,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Provides the application [GoRouter] instance.
///
/// Launches on [SplashScreen], then morphs to Login (or gracefully fades to
/// Home when signed in/guest). Intercepts Supabase OAuth callback deep links
/// so `go_router` never throws `GoException: no routes for location`.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.splashPath,
    redirect: (context, state) {
      final uri = state.uri;
      if (!isOAuthCallbackUri(uri)) {
        return null;
      }

      final hasSession = ref.read(authRepositoryProvider).currentUser != null;
      if (hasSession) {
        return AppRoutes.workoutPath;
      }

      if (state.matchedLocation == AppRoutes.loginCallbackPath) {
        return null;
      }

      if (uri.queryParameters.containsKey('code')) {
        return AppRoutes.loginCallbackPath;
      }

      return AppRoutes.loginPath;
    },
    errorBuilder: (context, state) {
      final hasSession = ref.read(authRepositoryProvider).currentUser != null;
      if (isOAuthCallbackUri(state.uri)) {
        return hasSession
            ? const WorkoutHomeScreen()
            : const OAuthCallbackScreen();
      }
      return hasSession ? const WorkoutHomeScreen() : const AuthScreen();
    },
    routes: [
      GoRoute(
        path: AppRoutes.splashPath,
        name: AppRoutes.splashName,
        pageBuilder: (context, state) => _morphPage(
          state: state,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        pageBuilder: (context, state) => _morphPage(
          state: state,
          child: const AuthScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.loginCallbackPath,
        name: AppRoutes.loginCallbackName,
        pageBuilder: (context, state) => _morphPage(
          state: state,
          child: const OAuthCallbackScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.posePath,
        name: AppRoutes.poseName,
        pageBuilder: (context, state) => _slideFadePage(
          state: state,
          child: const CameraPreviewScreen(),
        ),
      ),
      GoRoute(
        path: '${AppRoutes.workoutPath}/${AppRoutes.exerciseDetailPath}',
        name: AppRoutes.exerciseDetailName,
        pageBuilder: (context, state) {
          final key = state.pathParameters['exercise'] ?? 'squat';
          final info =
              findExerciseInfoByKey(key) ?? kDefaultExerciseCatalog.first;
          return _slideFadePage(
            state: state,
            child: ExerciseDetailScreen(info: info),
          );
        },
        routes: [
          GoRoute(
            path: AppRoutes.exerciseTimerPath,
            name: AppRoutes.exerciseTimerName,
            pageBuilder: (context, state) {
              final key = state.pathParameters['exercise'] ?? 'lunges';
              final info =
                  findExerciseInfoByKey(key) ?? kDefaultExerciseCatalog.first;
              return _slideFadePage(
                state: state,
                child: GuidedExerciseTimerScreen(info: info),
              );
            },
          ),
        ],
      ),
      StatefulShellRoute(
        navigatorContainerBuilder: (context, navigationShell, children) {
          return AnimatedBranchContainer(
            currentIndex: navigationShell.currentIndex,
            children: children,
          );
        },
        pageBuilder: (context, state, navigationShell) => _morphPage(
          state: state,
          child: ScaffoldWithNavBar(navigationShell: navigationShell),
        ),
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
                    pageBuilder: (context, state) => _slideFadePage(
                      state: state,
                      child: const ScheduleScreen(),
                    ),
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
