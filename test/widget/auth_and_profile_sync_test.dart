import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/router/app_routes.dart';
import 'package:form_ai/features/auth/domain/entities/auth_user.dart';
import 'package:form_ai/features/auth/domain/repositories/auth_repository.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/auth/presentation/screens/auth_screen.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/profile/presentation/screens/profile_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'history_screen_test.dart';
import 'profile_screen_test.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user, this.configured = true});

  AuthUser? user;
  final bool configured;
  final _controller = StreamController<AuthUser?>.broadcast();
  int signInCalls = 0;
  int signUpCalls = 0;
  int googleSignInCalls = 0;
  int signOutCalls = 0;

  @override
  bool get isConfigured => configured;

  @override
  AuthUser? get currentUser => user;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield user;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    signInCalls++;
    user = AuthUser(id: 'u1', email: email);
    _controller.add(user);
    return user!;
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    signUpCalls++;
    user = AuthUser(id: 'u1', email: email);
    _controller.add(user);
    return user!;
  }

  @override
  Future<void> signInWithGoogle() async {
    googleSignInCalls++;
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    user = null;
    _controller.add(null);
  }

  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  testWidgets('AuthScreen validates email and password with friendly messages', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(authRepo)],
        child: const MaterialApp(home: AuthScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('auth-email-field')));
    await tester.enterText(
      find.byKey(const ValueKey('auth-email-field')),
      'invalid-email',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('auth-password-field')),
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password-field')),
      '123',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('auth-submit-button')),
    );
    await tester.tap(find.byKey(const ValueKey('auth-submit-button')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );
    expect(authRepo.signInCalls, 0);

    // Toggle to Sign up mode.
    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Create account'), findsOneWidget);
  });

  testWidgets('ProfileScreen shows Sign in to sync when logged out', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository(user: null);
    final profileRepo = FakeProfileRepository();
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);
    addTearDown(historyRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
        ],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('profile-auth-logged-out')),
      findsOneWidget,
    );
    expect(find.text('Sign in to sync'), findsOneWidget);
  });

  testWidgets(
    'ProfileScreen shows email, sync status, and Sign out when logged in',
    (tester) async {
      final authRepo = FakeAuthRepository(
        user: const AuthUser(id: 'u1', email: 'tejas@example.com'),
      );
      final profileRepo = FakeProfileRepository();
      final historyRepo = FakeWorkoutHistoryRepository();
      addTearDown(authRepo.dispose);
      addTearDown(profileRepo.dispose);
      addTearDown(historyRepo.dispose);

      final router = GoRouter(
        initialLocation: AppRoutes.profilePath,
        routes: [
          GoRoute(
            path: AppRoutes.profilePath,
            name: AppRoutes.profileName,
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: AppRoutes.loginPath,
            name: AppRoutes.loginName,
            builder: (context, state) => const AuthScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(authRepo),
            profileRepositoryProvider.overrideWithValue(profileRepo),
            workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('profile-auth-logged-in')),
        findsOneWidget,
      );
      expect(find.text('tejas@example.com'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.byKey(const ValueKey('profile-sync-status')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('profile-sign-out-button')));
      await tester.pumpAndSettle();

      expect(authRepo.signOutCalls, 1);
      expect(find.text('Kinetiq'), findsOneWidget);
      expect(find.text('Move Smart. Train Right.'), findsOneWidget);
    },
  );
}
