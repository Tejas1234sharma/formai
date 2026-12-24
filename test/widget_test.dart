import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/auth/presentation/screens/splash_screen.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:material_ui/material_ui.dart';

import 'widget/auth_and_profile_sync_test.dart';
import 'widget/history_screen_test.dart';
import 'widget/profile_screen_test.dart';
import 'widget/schedule_screen_test.dart';

void main() {
  testWidgets(
    'FormAiApp shows Splash, routes to Login when signed out, and Guest opens Home dashboard',
    (tester) async {
      final historyRepo = FakeWorkoutHistoryRepository();
      final scheduleRepo = FakeScheduleRepository();
      final profileRepo = FakeProfileRepository();
      final authRepo = FakeAuthRepository(user: null);
      addTearDown(historyRepo.dispose);
      addTearDown(scheduleRepo.dispose);
      addTearDown(profileRepo.dispose);
      addTearDown(authRepo.dispose);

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

      // Splash screen shows immediately.
      expect(find.text('Kinetiq'), findsOneWidget);
      expect(find.text('Move Smart. Train Right.'), findsOneWidget);

      // Wait for splash timer and transition to Login screen.
      await tester.pump(SplashScreen.displayDuration);
      await tester.pumpAndSettle();

      expect(find.text('Kinetiq'), findsOneWidget);
      expect(find.text('Move Smart. Train Right.'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue as Guest'), findsOneWidget);

      // Tap Continue as Guest -> lands on 5-tab Home dashboard.
      await tester.ensureVisible(find.byKey(const ValueKey('auth-guest-button')));
      await tester.tap(find.byKey(const ValueKey('auth-guest-button')));
      await tester.pumpAndSettle();

      expect(find.text('Athlete'), findsOneWidget);
      expect(find.text('Activity'), findsOneWidget);
      expect(find.text('0/5'), findsOneWidget);
      expect(find.bySemanticsLabel('Home'), findsOneWidget);
      expect(find.bySemanticsLabel('Workouts'), findsOneWidget);
      expect(find.byKey(const ValueKey('nav-camera-button')), findsOneWidget);
      expect(find.bySemanticsLabel('Progress'), findsOneWidget);
      expect(find.bySemanticsLabel('Profile'), findsOneWidget);
    },
  );
}
