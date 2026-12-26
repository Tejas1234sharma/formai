import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/app/app.dart';
import 'package:form_ai/features/auth/presentation/providers/auth_providers.dart';
import 'package:form_ai/features/auth/presentation/screens/splash_screen.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/pose/domain/entities/camera_permission_state.dart';
import 'package:form_ai/features/pose/presentation/providers/camera_preview_controller.dart';
import 'package:form_ai/features/pose/presentation/providers/pose_detection_controller.dart';
import 'package:form_ai/features/profile/presentation/providers/profile_providers.dart';
import 'package:form_ai/features/schedule/presentation/providers/schedule_providers.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
import 'package:form_ai/features/workout/presentation/providers/push_up_tracker_controller.dart';
import 'package:form_ai/features/workout/presentation/providers/voice_coaching_controller.dart';
import 'package:form_ai/features/workout/presentation/widgets/exercise_card.dart';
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

  Widget buildTestApp(ProviderContainer container) {
    return UncontrolledProviderScope(
      container: container,
      child: const FormAiApp(),
    );
  }

  ProviderContainer createContainer() {
    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.granted,
    );
    final cameraService = FakeCameraService();
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
        cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
        cameraServiceProvider.overrideWithValue(cameraService),
        poseDetectorServiceProvider.overrideWithValue(
          FakePoseDetectorService(),
        ),
        voiceCoachProvider.overrideWithValue(FakeVoiceCoach()),
        workoutHistoryRepositoryProvider.overrideWithValue(
          FakeWorkoutHistoryRepository(),
        ),
        profileRepositoryProvider.overrideWithValue(FakeProfileRepository()),
        scheduleRepositoryProvider.overrideWithValue(FakeScheduleRepository()),
        reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
      ],
    );
    container.read(guestModeProvider.notifier).enterGuestMode();
    return container;
  }

  Future<void> pumpToWorkouts(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(buildTestApp(container));
    await tester.pump(SplashScreen.displayDuration);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Workouts'));
    await tester.pumpAndSettle();
  }

  testWidgets('lists 36 exercises and marks all 7 camera exercises with AI camera badge', (
    tester,
  ) async {
    final container = createContainer();
    addTearDown(container.dispose);

    await pumpToWorkouts(tester, container);

    expect(find.text('36 exercises'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.byKey(const ValueKey('camera-badge-squat')), findsOneWidget);
    expect(find.byKey(const ValueKey('camera-badge-push_up')), findsOneWidget);
    expect(find.byKey(const ValueKey('camera-badge-plank')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('camera-badge-lunges')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const ValueKey('camera-badge-lunges')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('camera-badge-jumping_jacks')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.byKey(const ValueKey('camera-badge-jumping_jacks')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('camera-badge-high_knees')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.byKey(const ValueKey('camera-badge-high_knees')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('camera-badge-mountain_climbers')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.byKey(const ValueKey('camera-badge-mountain_climbers')),
      findsOneWidget,
    );

    // Search for a non-camera exercise and verify no AI camera badge appears.
    await tester.enterText(
      find.byKey(const ValueKey('workouts-search-field')),
      'Burpees',
    );
    await tester.pumpAndSettle();
    expect(find.text('1 exercise'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ExerciseCard),
        matching: find.text('Burpees'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('camera-badge-burpees')), findsNothing);
  });

  testWidgets('filters exercises by category, difficulty, and favorites', (
    tester,
  ) async {
    final container = createContainer();
    addTearDown(container.dispose);

    await pumpToWorkouts(tester, container);

    // Filter by Stretching category (5 exercises).
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('category-chip-stretching')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('category-chip-stretching')));
    await tester.pumpAndSettle();
    expect(find.text('5 exercises'), findsOneWidget);
    expect(find.text('Cobra Stretch'), findsOneWidget);

    // Favorite Cobra Stretch and switch to Favorites filter.
    await tester.tap(find.byKey(const ValueKey('favorite-toggle-cobra_stretch')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('category-chip-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter-chip-favorites')));
    await tester.pumpAndSettle();
    expect(find.text('1 exercise'), findsOneWidget);
    expect(find.text('Cobra Stretch'), findsOneWidget);

    // Turn off Favorites and filter by Advanced difficulty.
    await tester.tap(find.byKey(const ValueKey('filter-chip-favorites')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('difficulty-chip-advanced')),
      200,
      scrollable: find.byType(Scrollable).at(1),
    );
    await tester.tap(find.byKey(const ValueKey('difficulty-chip-advanced')));
    await tester.pumpAndSettle();
    expect(find.text('2 exercises'), findsOneWidget);
    expect(find.text('Diamond Push-up'), findsOneWidget);
    expect(find.text('Burpees'), findsOneWidget);
  });

  testWidgets(
    'tapping Push-up opens detail screen and Start with Camera pre-selects it',
    (tester,
  ) async {
    final container = createContainer();
    addTearDown(container.dispose);

    await pumpToWorkouts(tester, container);

    await tester.ensureVisible(
      find.descendant(
        of: find.byType(ExerciseCard),
        matching: find.text('Push-up'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(ExerciseCard),
        matching: find.text('Push-up'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start with Camera'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('How to perform'), 200);
    expect(find.text('How to perform'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Camera Setup & Thresholds'),
      200,
    );
    expect(find.textContaining('Bottom elbow < 90°'), findsOneWidget);
    expect(find.textContaining('portrait mode'), findsOneWidget);

    await tester.tap(find.text('Start with Camera'));
    await tester.pumpAndSettle();

    expect(container.read(selectedExerciseProvider), WorkoutExercise.pushUp);
    expect(find.byKey(const ValueKey('pushUp-rep-count')), findsOneWidget);
  });

  testWidgets(
    'tapping Plank opens detail screen and Start with Camera pre-selects Plank',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.ensureVisible(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Plank'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Plank'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start with Camera'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('How to perform'), 200);
      expect(find.text('How to perform'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(container.read(selectedExerciseProvider), WorkoutExercise.plank);
      expect(find.byKey(const ValueKey('plank-timer')), findsOneWidget);
    },
  );

  testWidgets(
    'tapping Lunges shows AI badge and Start with Camera pre-selects Lunges',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.enterText(
        find.byKey(const ValueKey('workouts-search-field')),
        'Lunges',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('camera-badge-lunges')), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Lunges'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start with Camera'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(container.read(selectedExerciseProvider), WorkoutExercise.lunges);
      expect(find.byKey(const ValueKey('lunges-rep-count')), findsOneWidget);
    },
  );

  testWidgets(
    'tapping Jumping Jacks shows AI badge and Start with Camera pre-selects it',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.enterText(
        find.byKey(const ValueKey('workouts-search-field')),
        'Jumping Jacks',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('camera-badge-jumping_jacks')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Jumping Jacks'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start with Camera'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(
        container.read(selectedExerciseProvider),
        WorkoutExercise.jumpingJacks,
      );
      expect(
        find.byKey(const ValueKey('jumpingJacks-rep-count')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tapping High Knees shows AI badge and Start with Camera pre-selects it',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.enterText(
        find.byKey(const ValueKey('workouts-search-field')),
        'High Knees',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('camera-badge-high_knees')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('High Knees'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start with Camera'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(
        container.read(selectedExerciseProvider),
        WorkoutExercise.highKnees,
      );
      expect(find.byKey(const ValueKey('highKnees-rep-count')), findsOneWidget);
    },
  );

  testWidgets(
    'tapping Mountain Climbers shows AI badge and Start with Camera pre-selects it',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.enterText(
        find.byKey(const ValueKey('workouts-search-field')),
        'Mountain Climbers',
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('camera-badge-mountain_climbers')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Mountain Climbers'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start with Camera'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(
        container.read(selectedExerciseProvider),
        WorkoutExercise.mountainClimbers,
      );
      expect(
        find.byKey(const ValueKey('mountainClimbers-rep-count')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'tapping non-camera exercise shows Start Timer and opens guided timer',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.enterText(
        find.byKey(const ValueKey('workouts-search-field')),
        'Glute Bridge',
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(ExerciseCard),
          matching: find.text('Glute Bridge'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Start Timer'), findsOneWidget);
      expect(find.text('Start with Camera'), findsNothing);

      await tester.tap(find.text('Start Timer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byKey(const ValueKey('timer-phase-label')), findsOneWidget);
      expect(find.byKey(const ValueKey('timer-done-set-button')), findsOneWidget);
    },
  );
}
