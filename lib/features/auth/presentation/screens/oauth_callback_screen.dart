import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/auth_providers.dart';

/// Temporary screen shown while Supabase finishes exchanging an OAuth `?code=`
/// deep link into a signed-in session.
class OAuthCallbackScreen extends ConsumerStatefulWidget {
  const OAuthCallbackScreen({super.key});

  static const Duration fallbackTimeout = Duration(seconds: 8);

  @override
  ConsumerState<OAuthCallbackScreen> createState() =>
      _OAuthCallbackScreenState();
}

class _OAuthCallbackScreenState extends ConsumerState<OAuthCallbackScreen> {
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _resolveNow());
    _timeoutTimer = Timer(
      OAuthCallbackScreen.fallbackTimeout,
      _handleTimeout,
    );
  }

  void _resolveNow() {
    if (!mounted) return;
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user != null) {
      _timeoutTimer?.cancel();
      ref.read(guestModeProvider.notifier).exitGuestMode();
      unawaited(ref.read(syncControllerProvider.notifier).syncNow());
      context.goNamed(AppRoutes.workoutName);
    }
  }

  void _handleTimeout() {
    if (!mounted) return;
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user != null) {
      context.goNamed(AppRoutes.workoutName);
    } else {
      context.goNamed(AppRoutes.loginName);
    }
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authUserProvider, (previous, next) {
      final user = next.value;
      if (user != null && mounted) {
        _timeoutTimer?.cancel();
        ref.read(guestModeProvider.notifier).exitGuestMode();
        unawaited(ref.read(syncControllerProvider.notifier).syncNow());
        context.goNamed(AppRoutes.workoutName);
      }
    });

    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(height: AppSpacing.s16),
              Text(
                'Signing you in...',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
