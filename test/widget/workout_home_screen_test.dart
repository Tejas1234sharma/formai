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
import 'package:material_ui/material_ui.dart';

import '../features/pose/camera_preview_controller_test.dart';
import '../features/pose/pose_detection_controller_test.dart';
import '../features/workout/voice_coaching_policy_test.dart';
import 'auth_and_profile_sync_test.dart';
import 'history_screen_test.dart';
import 'profile_screen_test.dart';
import 'schedule_screen_test.dart';

void main() {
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

  testWidgets('lists Squat, Push-up, and Plank with metadata cards', (
    tester,
  ) async {
    final container = createContainer();
    addTearDown(container.dispose);

    await pumpToWorkouts(tester, container);

    expect(find.text('Squat'), findsOneWidget);
    expect(find.textContaining('Quads'), findsOneWidget);
    expect(find.text('~8 kcal/min'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Squat'),
          matching: find.byType(Card),
        ),
        matching: find.text('Beginner'),
      ),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(find.text('Push-up'), 200);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.textContaining('Chest'), findsOneWidget);
    expect(find.text('Intermediate'), findsOneWidget);
    expect(find.text('~7 kcal/min'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Plank'), 200);
    expect(find.text('Plank'), findsOneWidget);
    expect(find.textContaining('Abs'), findsOneWidget);
    expect(find.text('~5 kcal/min'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Plank'),
          matching: find.byType(Card),
        ),
        matching: find.text('Beginner'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'tapping Push-up opens detail screen and Start with Camera pre-selects it',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.drag(find.byType(ListView).last, const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Push-up'));
      await tester.pumpAndSettle();

      expect(find.text('How to perform'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Common mistakes'), 200);
      expect(find.text('Common mistakes'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('What Kinetiq checks'), 200);
      expect(find.text('What Kinetiq checks'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Camera Setup & Thresholds'),
        200,
      );
      expect(find.textContaining('Bottom elbow < 90°'), findsOneWidget);
      expect(find.textContaining('portrait mode'), findsOneWidget);
      expect(find.text('Start with Camera'), findsOneWidget);

      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(container.read(selectedExerciseProvider), WorkoutExercise.pushUp);
      expect(find.byKey(const ValueKey('pushUp-rep-count')), findsOneWidget);
    },
  );

  testWidgets(
    'tapping Plank opens detail screen and Start with Camera pre-selects Plank',
    (tester) async {
      final container = createContainer();
      addTearDown(container.dispose);

      await pumpToWorkouts(tester, container);

      await tester.scrollUntilVisible(
        find.text('Plank'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Plank'));
      await tester.pumpAndSettle();

      expect(find.text('How to perform'), findsOneWidget);
      await tester.tap(find.text('Start with Camera'));
      await tester.pumpAndSettle();

      expect(container.read(selectedExerciseProvider), WorkoutExercise.plank);
      expect(find.byKey(const ValueKey('plank-timer')), findsOneWidget);
    },
  );
}
