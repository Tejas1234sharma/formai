import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/form_ai_logo.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/usecases/auth_validator.dart';
import '../providers/auth_providers.dart';
import '../widgets/google_sign_in_button.dart';

/// Classic minimalist login screen with staggered fade-in entrance.
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _entryController;
  late final Animation<double> _logoFade;
  late final Animation<Offset> _logoSlide;
  late final Animation<double> _headerFade;
  late final Animation<double> _formFade;
  late final Animation<Offset> _formSlide;

  bool _isSignUp = false;
  bool _obscurePassword = true;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _logoFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
    );
    _logoSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
    );
    _headerFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.18, 0.65, curve: Curves.easeOut),
    );
    _formFade = CurvedAnimation(
      parent: _entryController,
      curve: const Interval(0.32, 1.0, curve: Curves.easeOut),
    );
    _formSlide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.32, 1.0, curve: Curves.easeOutCubic),
      ),
    );
    unawaited(_entryController.forward());
  }

  @override
  void dispose() {
    _entryController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmail() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final authRepo = ref.read(authRepositoryProvider);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isSignUp) {
        await authRepo.signUpWithEmail(email: email, password: password);
      } else {
        await authRepo.signInWithEmail(email: email, password: password);
      }

      ref.read(guestModeProvider.notifier).exitGuestMode();
      unawaited(ref.read(syncControllerProvider.notifier).syncNow());
      if (mounted) {
        context.goNamed(AppRoutes.workoutName);
      }
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage = 'Something went wrong. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } on AuthFailure catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _errorMessage =
              'Could not start Google sign-in. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _continueAsGuest() {
    ref.read(guestModeProvider.notifier).enterGuestMode();
    context.goNamed(AppRoutes.workoutName);
  }

  @override
  Widget build(BuildContext context) {
    // Navigate to Home automatically once OAuth completes.
    ref.listen(authUserProvider, (previous, next) {
      final user = next.value;
      if (user != null && mounted) {
        ref.read(guestModeProvider.notifier).exitGuestMode();
        unawaited(ref.read(syncControllerProvider.notifier).syncNow());
        context.goNamed(AppRoutes.workoutName);
      }
    });

    final authRepo = ref.watch(authRepositoryProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.s32,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.s16),
                FadeTransition(
                  opacity: _logoFade,
                  child: SlideTransition(
                    position: _logoSlide,
                    child: const Center(child: FormAiLogo(size: 132)),
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                FadeTransition(
                  opacity: _headerFade,
                  child: Column(
                    children: [
                      Text(
                        'Kinetiq',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayLarge?.copyWith(
                          fontSize: 44,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s8),
                      Text(
                        'Move Smart. Train Right.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                FadeTransition(
                  opacity: _formFade,
                  child: SlideTransition(
                    position: _formSlide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GoogleSignInButton(
                          key: const ValueKey('auth-google-button'),
                          onPressed: _isSubmitting ? null : _submitGoogle,
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                              ),
                              child: Text(
                                'or',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        Row(
                          children: [
                            Expanded(
                              child: _ModeTab(
                                label: 'Sign in',
                                selected: !_isSignUp,
                                onTap: () => setState(() {
                                  _isSignUp = false;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                            Expanded(
                              child: _ModeTab(
                                label: 'Sign up',
                                selected: _isSignUp,
                                onTap: () => setState(() {
                                  _isSignUp = true;
                                  _errorMessage = null;
                                }),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.s24),
                        TextFormField(
                          key: const ValueKey('auth-email-field'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined, size: 20),
                          ),
                          validator: AuthValidator.validateEmail,
                        ),
                        const SizedBox(height: AppSpacing.s16),
                        TextFormField(
                          key: const ValueKey('auth-password-field'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submitEmail(),
                          decoration: InputDecoration(
                            hintText: 'Password',
                            prefixIcon: const Icon(
                              Icons.lock_outline,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                              ),
                            ),
                          ),
                          validator: AuthValidator.validatePassword,
                        ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: AppSpacing.s16),
                          Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s24),
                        GradientButton(
                          key: const ValueKey('auth-submit-button'),
                          onPressed: _isSubmitting ? null : _submitEmail,
                          label: _isSubmitting
                              ? 'Please wait...'
                              : (_isSignUp ? 'Create account' : 'Sign in'),
                        ),
                        if (!authRepo.isConfigured) ...[
                          const SizedBox(height: AppSpacing.s16),
                          Text(
                            'Cloud sign-in unavailable offline. Continue as guest below.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.s16),
                        Center(
                          child: TextButton(
                            key: const ValueKey('auth-guest-button'),
                            onPressed: _isSubmitting ? null : _continueAsGuest,
                            child: Text(
                              'Continue as Guest',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeColor = colorScheme.onSurface;
    final inactiveColor = colorScheme.onSurfaceVariant;

    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? activeColor : colorScheme.outline,
              width: selected ? 2 : 1,
            ),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? activeColor : inactiveColor,
          ),
        ),
      ),
    );
  }
}
