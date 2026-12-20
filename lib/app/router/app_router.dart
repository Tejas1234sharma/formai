import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../core/widgets/placeholder_screen.dart';
import '../../core/widgets/scaffold_with_nav_bar.dart';
import '../../features/history/presentation/screens/history_screen.dart';
import '../../features/pose/presentation/screens/camera_preview_screen.dart';
import 'app_routes.dart';

part 'app_router.g.dart';

/// Provides the application [GoRouter] instance.
///
/// Routes currently point to [PlaceholderScreen] until features are built.
@Riverpod(keepAlive: true)
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.workoutPath,
    routes: [
      GoRoute(
        path: AppRoutes.loginPath,
        name: AppRoutes.loginName,
        builder: (context, state) => const PlaceholderScreen(title: 'Auth'),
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
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.workoutPath,
                name: AppRoutes.workoutName,
                builder: (context, state) => PlaceholderScreen(
                  title: 'Workout',
                  actionLabel: 'Open Camera Preview',
                  onActionPressed: () => context.pushNamed(AppRoutes.poseName),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.historyPath,
                name: AppRoutes.historyName,
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profilePath,
                name: AppRoutes.profileName,
                builder: (context, state) =>
                    const PlaceholderScreen(title: 'Profile'),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
