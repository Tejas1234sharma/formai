import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';
import 'package:form_ai/app/router/app_router.dart';
import 'package:form_ai/features/auth/domain/entities/auth_user.dart';
import 'package:form_ai/features/auth/domain/repositories/auth_repository.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';

import '../features/auth/cloud_sync_service_test.dart';
import 'history_screen_test.dart';
import 'profile_screen_test.dart';
import 'schedule_screen_test.dart';

class _EmittingAuthRepository implements AuthRepository {
  _EmittingAuthRepository([this.user]);

  AuthUser? user;
  final _controller = StreamController<AuthUser?>.broadcast();

  void emitUser(AuthUser? next) {
    user = next;
    _controller.add(next);
  }

  @override
  bool get isConfigured => true;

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
    final next = AuthUser(id: 'u1', email: email);
    emitUser(next);
    return next;
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    final next = AuthUser(id: 'u1', email: email);
    emitUser(next);
    return next;
  }

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async => emitUser(null);

  void dispose() {
    unawaited(_controller.close());
  }
}

void main() {
  group('isOAuthCallbackUri', () {
    test('detects Supabase custom scheme and path callbacks', () {
      expect(
        isOAuthCallbackUri(
          Uri.parse('io.formai.app://login-callback/?code=abc123'),
        ),
        isTrue,
      );
      expect(
        isOAuthCallbackUri(Uri.parse('io.formai.app://login-callback')),
        isTrue,
      );
      expect(
        isOAuthCallbackUri(Uri.parse('/login-callback?code=xyz')),
        isTrue,
      );
      expect(isOAuthCallbackUri(Uri.parse('/workout')), isFalse);
      expect(isOAuthCallbackUri(Uri.parse('/login')), isFalse);
    });
  });

  testWidgets(
    'OAuth callback with code shows loader then navigates to Home on session',
    (tester) async {
      final authRepo = _EmittingAuthRepository(null);
      final historyRepo = FakeWorkoutHistoryRepository();
      final profileRepo = FakeProfileRepository();
      final scheduleRepo = FakeScheduleRepository();
      addTearDown(authRepo.dispose);
      addTearDown(historyRepo.dispose);
      addTearDown(profileRepo.dispose);
      addTearDown(scheduleRepo.dispose);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          localSyncStoreProvider.overrideWithValue(FakeLocalSyncStore()),
          remoteSyncDataSourceProvider.overrideWithValue(
            FakeRemoteSyncDataSource(),
          ),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FormAiApp(),
        ),
      );
      await tester.pump();

      // Simulate Android delivering the deep link callback URI.
      container
          .read(appRouterProvider)
          .go('io.formai.app://login-callback/?code=test_pkce_code');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Signing you in...'), findsOneWidget);
      expect(find.text('Page Not Found'), findsNothing);

      // Simulate Supabase finishing PKCE code exchange and emitting session.
      authRepo.emitUser(const AuthUser(id: 'g-1', email: 'google@example.com'));
      await tester.pumpAndSettle();

      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Signing you in...'), findsNothing);
    },
  );

  testWidgets(
    'OAuth callback without code or session redirects cleanly to Login',
    (tester) async {
      final authRepo = _EmittingAuthRepository(null);
      final historyRepo = FakeWorkoutHistoryRepository();
      final profileRepo = FakeProfileRepository();
      final scheduleRepo = FakeScheduleRepository();
      addTearDown(authRepo.dispose);
      addTearDown(historyRepo.dispose);
      addTearDown(profileRepo.dispose);
      addTearDown(scheduleRepo.dispose);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          localSyncStoreProvider.overrideWithValue(FakeLocalSyncStore()),
          remoteSyncDataSourceProvider.overrideWithValue(
            FakeRemoteSyncDataSource(),
          ),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FormAiApp(),
        ),
      );
      await tester.pump();

      container.read(appRouterProvider).go('io.formai.app://login-callback');
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Page Not Found'), findsNothing);
    },
  );

  testWidgets(
    'OAuth callback when already signed in goes straight to Home',
    (tester) async {
      final authRepo = _EmittingAuthRepository(
        const AuthUser(id: 'g-1', email: 'google@example.com'),
      );
      final historyRepo = FakeWorkoutHistoryRepository();
      final profileRepo = FakeProfileRepository();
      final scheduleRepo = FakeScheduleRepository();
      addTearDown(authRepo.dispose);
      addTearDown(historyRepo.dispose);
      addTearDown(profileRepo.dispose);
      addTearDown(scheduleRepo.dispose);

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          localSyncStoreProvider.overrideWithValue(FakeLocalSyncStore()),
          remoteSyncDataSourceProvider.overrideWithValue(
            FakeRemoteSyncDataSource(),
          ),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const FormAiApp(),
        ),
      );
      await tester.pump();

      container
          .read(appRouterProvider)
          .go('io.formai.app://login-callback/?code=already_done');
      await tester.pumpAndSettle();

      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('Page Not Found'), findsNothing);
    },
  );
}
