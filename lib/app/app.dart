import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_constants.dart';
import '../features/auth/presentation/providers/auth_providers.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

/// Root widget for the FormAI application.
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

    return MaterialApp.router(
      title: AppConstants.appName,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
