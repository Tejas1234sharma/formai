import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/motion.dart';
import '../providers/auth_providers.dart';

/// Clean minimalist intro splash screen whose logo and wordmark morph smoothly
/// into the Login screen via a shared [Hero] transition (or fade gracefully
/// into Home for signed-in / guest users).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Visible duration before morphing to Login or fading to Home.
  static const Duration displayDuration = Duration(milliseconds: 1500);

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _textFade;
  late final Animation<double> _textSlide;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _logoFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.58, curve: KinetiqMotion.curve),
    );
    _logoScale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.65, curve: KinetiqMotion.curve),
      ),
    );
    _textFade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.28, 1.0, curve: KinetiqMotion.curve),
    );
    _textSlide = Tween<double>(begin: 10.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.28, 1.0, curve: KinetiqMotion.curve),
      ),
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
    final displaySize = Theme.of(context).textTheme.displayLarge?.fontSize ?? 40;

    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Transform.scale(
              scale: _logoScale.value,
              child: KinetiqBrandLockup(
                logoSize: 188,
                titleFontSize: displaySize,
                logoOpacity: _logoFade.value,
                textOpacity: _textFade.value,
                textOffsetY: _textSlide.value,
              ),
            );
          },
        ),
      ),
    );
  }
}
