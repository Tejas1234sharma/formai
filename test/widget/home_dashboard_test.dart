import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/pose/domain/entities/camera_permission_state.dart';
import 'package:form_ai/features/pose/presentation/providers/camera_preview_controller.dart';
import 'package:form_ai/features/pose/presentation/providers/pose_detection_controller.dart';
import 'package:form_ai/features/profile/domain/entities/user_profile.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/profile/presentation/providers/weekly_goal_provider.dart';
import 'package:form_ai/features/profile/presentation/screens/profile_screen.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:form_ai/features/workout/presentation/providers/voice_coaching_controller.dart';
import 'package:form_ai/features/workout/presentation/screens/workout_home_screen.dart';
import 'package:form_ai/features/workout/presentation/widgets/activity_ring_card.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/pose/camera_preview_controller_test.dart';
import '../features/pose/pose_detection_controller_test.dart';
import '../features/workout/voice_coaching_policy_test.dart';
import 'auth_and_profile_sync_test.dart';
import 'history_screen_test.dart';
import 'profile_screen_test.dart';
import 'schedule_screen_test.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ActivityRingCard.calculateProgress', () {
    test('computes fractional progress and clamps edge cases', () {
      expect(ActivityRingCard.calculateProgress(done: 0, goal: 5), 0.0);
      expect(
        ActivityRingCard.calculateProgress(done: 3, goal: 5),
        closeTo(0.6, 0.0001),
      );
      expect(ActivityRingCard.calculateProgress(done: 7, goal: 5), 1.0);
      expect(ActivityRingCard.calculateProgress(done: 3, goal: 0), 0.0);
      expect(ActivityRingCard.calculateProgress(done: -1, goal: 5), 0.0);
    });
  });

  testWidgets('Home dashboard shows empty state hints and Athlete fallback', (
    tester,
  ) async {
    final historyRepo = FakeWorkoutHistoryRepository();
    final profileRepo = FakeProfileRepository();
    final scheduleRepo = FakeScheduleRepository();
    addTearDown(historyRepo.dispose);
    addTearDown(profileRepo.dispose);
    addTearDown(scheduleRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          cameraPermissionRepositoryProvider.overrideWithValue(
            FakeCameraPermissionRepository(
              status: CameraPermissionState.granted,
            ),
          ),
          cameraServiceProvider.overrideWithValue(FakeCameraService()),
          poseDetectorServiceProvider.overrideWithValue(
            FakePoseDetectorService(),
          ),
          voiceCoachProvider.overrideWithValue(FakeVoiceCoach()),
        ],
        child: const MaterialApp(home: WorkoutHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-user-name'))).data,
      'Athlete',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-ring-ratio'))).data,
      '0/5',
    );
    expect(
      find.byKey(const ValueKey('home-empty-activity-hint')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('home-weekly-minutes')))
          .data,
      '0',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-weekly-reps'))).data,
      '0',
    );
  });

  testWidgets('Home dashboard shows profile name, 3/5 ring, and weekly stats', (
    tester,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 9, 0);
    final historyRepo = FakeWorkoutHistoryRepository([
      WorkoutSessionRecord(
        id: 1,
        exercise: WorkoutExercise.squat,
        startedAt: today,
        endedAt: today.add(const Duration(minutes: 5)),
        reps: 20,
        plankDuration: Duration.zero,
        sessionDuration: const Duration(minutes: 5),
        caloriesBurned: 30.0,
        synced: false,
        updatedAt: today,
      ),
      WorkoutSessionRecord(
        id: 2,
        exercise: WorkoutExercise.pushUp,
        startedAt: today.subtract(const Duration(days: 1)),
        endedAt: today
            .subtract(const Duration(days: 1))
            .add(const Duration(minutes: 4)),
        reps: 15,
        plankDuration: Duration.zero,
        sessionDuration: const Duration(minutes: 4),
        caloriesBurned: 18.0,
        synced: false,
        updatedAt: today,
      ),
      WorkoutSessionRecord(
        id: 3,
        exercise: WorkoutExercise.plank,
        startedAt: today.subtract(const Duration(days: 2)),
        endedAt: today
            .subtract(const Duration(days: 2))
            .add(const Duration(minutes: 2)),
        reps: 0,
        plankDuration: const Duration(seconds: 75),
        sessionDuration: const Duration(minutes: 2),
        caloriesBurned: 8.0,
        synced: false,
        updatedAt: today,
      ),
    ]);
    final profileRepo = FakeProfileRepository(
      UserProfile(
        name: 'Riya',
        age: 25,
        heightCm: 168,
        weightKg: 62,
        goal: FitnessGoal.stayFit,
        updatedAt: today,
      ),
    );
    final scheduleRepo = FakeScheduleRepository();
    addTearDown(historyRepo.dispose);
    addTearDown(profileRepo.dispose);
    addTearDown(scheduleRepo.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutHistoryRepositoryProvider.overrideWithValue(historyRepo),
          profileRepositoryProvider.overrideWithValue(profileRepo),
          scheduleRepositoryProvider.overrideWithValue(scheduleRepo),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
        ],
        child: const MaterialApp(home: WorkoutHomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-user-name'))).data,
      'Riya',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-ring-ratio'))).data,
      '3/5',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('home-weekly-calories')))
          .data,
      '56 kcal',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('home-weekly-minutes')))
          .data,
      '11',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('home-weekly-reps'))).data,
      '35',
    );
    expect(find.byKey(const ValueKey('home-empty-activity-hint')), findsNothing);
    expect(find.byKey(const ValueKey('quick-start-squat')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-start-pushUp')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-start-plank')), findsOneWidget);
    expect(find.byKey(const ValueKey('quick-start-lunges')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('quick-start-jumpingJacks')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.byKey(const ValueKey('quick-start-jumpingJacks')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('quick-start-highKnees')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey('quick-start-highKnees')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('quick-start-mountainClimbers')),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.byKey(const ValueKey('quick-start-mountainClimbers')),
      findsOneWidget,
    );
  });

  testWidgets('Profile weekly goal stepper updates and persists goal', (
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

    expect(container.read(weeklyGoalControllerProvider), 5);
    await tester.ensureVisible(
      find.byKey(const ValueKey('profile-goal-increase')),
    );
    await tester.tap(find.byKey(const ValueKey('profile-goal-increase')));
    await tester.pumpAndSettle();

    expect(container.read(weeklyGoalControllerProvider), 6);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(kWeeklyWorkoutGoalPrefsKey), 6);
  });
}
