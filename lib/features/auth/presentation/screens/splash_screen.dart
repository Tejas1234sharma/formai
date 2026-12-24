import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/form_ai_logo.dart';
import '../providers/auth_providers.dart';

/// Clean minimalist animated intro splash screen shown at app launch.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Visible duration before routing to Home (signed in) or Login.
  static const Duration displayDuration = Duration(milliseconds: 1500);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );
    unawaited(_controller.forward());

    _navTimer = Timer(SplashScreen.displayDuration, _navigateNext);
  }

  void _navigateNext() {
    if (!mounted) return;
    final authRepo = ref.read(authRepositoryProvider);
    final isGuest = ref.read(guestModeProvider);
    if (authRepo.currentUser != null || isGuest) {
      context.goNamed(AppRoutes.workoutName);
    } else {
      context.goNamed(AppRoutes.loginName);
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FormAiLogo(size: 164),
                const SizedBox(height: AppSpacing.s24),
                Text('Kinetiq', style: theme.textTheme.displayLarge),
                const SizedBox(height: AppSpacing.s8),
                Text(
                  'Move Smart. Train Right.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
