import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';
import 'package:form_ai/core/theme/theme_mode_provider.dart';
import 'package:form_ai/features/auth/domain/entities/auth_user.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/auth/presentation/screens/splash_screen.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/profile/presentation/screens/profile_screen.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_and_profile_sync_test.dart';
import 'history_screen_test.dart';
import 'profile_screen_test.dart';
import 'schedule_screen_test.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('signed-in user skips Login after Splash and lands on Home', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository(
      user: const AuthUser(id: 'u-1', email: 'tejas@example.com'),
    );
    final historyRepo = FakeWorkoutHistoryRepository();
    final profileRepo = FakeProfileRepository();
    final scheduleRepo = FakeScheduleRepository();
    addTearDown(authRepo.dispose);
    addTearDown(historyRepo.dispose);
    addTearDown(profileRepo.dispose);
    addTearDown(scheduleRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(authRepo),
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
        child: const FormAiApp(),
      ),
    );

    expect(find.text('Move Smart. Train Right.'), findsOneWidget);

    await tester.pump(SplashScreen.displayDuration);
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Activity'), findsOneWidget);
  });

  testWidgets('Profile theme selector defaults to Light and persists switches', (
    tester,
  ) async {
    final authRepo = FakeAuthRepository(user: null);
    final profileRepo = FakeProfileRepository();
    final historyRepo = FakeWorkoutHistoryRepository();
    addTearDown(authRepo.dispose);
    addTearDown(profileRepo.dispose);
    addTearDown(historyRepo.dispose);

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepo),
        profileRepositoryProvider.overrideWithValue(profileRepo),
        workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
    expect(find.byKey(const ValueKey('profile-theme-card')), findsOneWidget);

    // Switch to Dark
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeControllerProvider), ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(kThemeModePrefsKey), 'dark');

    // Switch to System
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(container.read(themeModeControllerProvider), ThemeMode.system);
    expect(prefs.getString(kThemeModePrefsKey), 'system');
  });
}
