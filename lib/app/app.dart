import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_provider.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart';

/// Root widget for the Kinetiq application.
class FormAiApp extends ConsumerStatefulWidget {
  const FormAiApp({super.key});

  @override
  ConsumerState<FormAiApp> createState() => _FormAiAppState();
}

class _FormAiAppState extends ConsumerState<FormAiApp> {
  @override
  void initState() {
    super.initState();
    // Run a non-blocking sync attempt on app start when configured & logged in.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(syncControllerProvider.notifier).syncNow());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeControllerProvider);

    // Globally listen to Supabase auth changes so OAuth sign-in always lands
    // on Home automatically regardless of which screen is active.
    ref.listen(authUserProvider, (previous, next) {
      final prevUser = previous?.value;
      final nextUser = next.value;
      if (prevUser == null && nextUser != null) {
        ref.read(guestModeProvider.notifier).exitGuestMode();
        unawaited(ref.read(syncControllerProvider.notifier).syncNow());

        final currentLocation = router.routerDelegate.currentConfiguration.uri
            .path;
        if (currentLocation == AppRoutes.loginPath ||
            currentLocation == AppRoutes.loginCallbackPath) {
          router.goNamed(AppRoutes.workoutName);
        }
      }
    });

    return MaterialApp.router(
      title: AppConstants.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
