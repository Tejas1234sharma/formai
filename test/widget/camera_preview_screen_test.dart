import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/domain/entities/camera_lens.dart';
import 'package:form_ai/features/pose/domain/entities/camera_permission_state.dart';
import 'package:form_ai/features/history/presentation/providers/history_providers.dart';
import 'package:form_ai/features/pose/presentation/providers/camera_preview_controller.dart';
import 'package:form_ai/features/pose/presentation/providers/pose_detection_controller.dart';
import 'package:form_ai/features/pose/presentation/screens/camera_preview_screen.dart';
import 'package:form_ai/features/workout/presentation/providers/voice_coaching_controller.dart';
import 'package:material_ui/material_ui.dart';

import '../features/pose/camera_preview_controller_test.dart';
import '../features/pose/pose_detection_controller_test.dart';
import '../features/workout/voice_coaching_policy_test.dart';
import 'history_screen_test.dart';

void main() {
  Widget buildTestApp({
    required FakeCameraPermissionRepository permissionRepo,
    required FakeCameraService cameraService,
  }) {
    return ProviderScope(
      overrides: [
        cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
        cameraServiceProvider.overrideWithValue(cameraService),
        poseDetectorServiceProvider.overrideWithValue(
          FakePoseDetectorService(),
        ),
        voiceCoachProvider.overrideWithValue(FakeVoiceCoach()),
        workoutHistoryRepositoryProvider.overrideWithValue(
          FakeWorkoutHistoryRepository(),
        ),
      ],
      child: const MaterialApp(home: CameraPreviewScreen()),
    );
  }

  testWidgets('renders explanation screen before requesting camera permission', (
    tester,
  ) async {
    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.unknown,
    );
    final cameraService = FakeCameraService();

    await tester.pumpWidget(
      buildTestApp(
        permissionRepo: permissionRepo,
        cameraService: cameraService,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Camera access for Kinetiq'), findsOneWidget);
    expect(find.text('Allow Camera'), findsOneWidget);
    expect(permissionRepo.requestCalls, 0);
  });

  testWidgets('renders denied error state with Try Again when user denies', (
    tester,
  ) async {
    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.denied,
      requestResult: CameraPermissionState.denied,
    );
    final cameraService = FakeCameraService();

    await tester.pumpWidget(
      buildTestApp(
        permissionRepo: permissionRepo,
        cameraService: cameraService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Allow Camera'));
    await tester.pumpAndSettle();

    expect(find.text('Camera permission needed'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
    expect(permissionRepo.requestCalls, 1);
  });

  testWidgets('renders Open Settings when permanently denied', (tester) async {
    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.permanentlyDenied,
    );
    final cameraService = FakeCameraService();

    await tester.pumpWidget(
      buildTestApp(
        permissionRepo: permissionRepo,
        cameraService: cameraService,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Camera permission disabled'), findsOneWidget);
    expect(find.text('Open Settings'), findsOneWidget);

    await tester.tap(find.text('Open Settings'));
    await tester.pump();
    expect(permissionRepo.openSettingsCalls, 1);
  });

  testWidgets('renders front camera preview and switches to back camera', (
    tester,
  ) async {
    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.granted,
    );
    final cameraService = FakeCameraService(
      lenses: const [CameraLens.front, CameraLens.back],
    );

    await tester.pumpWidget(
      buildTestApp(
        permissionRepo: permissionRepo,
        cameraService: cameraService,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Front Camera'), findsOneWidget);
    expect(find.byKey(const ValueKey('preview-front')), findsOneWidget);

    await tester.tap(find.byTooltip('Switch camera'));
    await tester.pumpAndSettle();

    expect(find.text('Back Camera'), findsOneWidget);
    expect(find.byKey(const ValueKey('preview-back')), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
    expect(find.text('Push-up'), findsOneWidget);
    expect(find.text('Plank'), findsOneWidget);
    expect(find.text('Lunges'), findsOneWidget);
    expect(find.byKey(const ValueKey('squat-rep-count')), findsOneWidget);
    expect(find.text('REPS'), findsOneWidget);
    expect(find.byTooltip('Reset reps'), findsOneWidget);

    await tester.tap(find.text('Push-up'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('pushUp-rep-count')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('pushUp-rep-count')))
          .data,
      '0',
    );
    expect(find.text('Arms straight'), findsOneWidget);
    expect(find.text('Hands under shoulders'), findsOneWidget);
    expect(find.text('Back straight'), findsOneWidget);
    expect(find.text('Body in frame'), findsOneWidget);
    expect(find.textContaining('Elbow'), findsOneWidget);
    expect(
      cameraService.sessions.last.lockedOrientations,
      everyElement(DeviceOrientation.portraitUp),
    );

    await tester.tap(find.text('Plank'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('plank-timer')), findsOneWidget);
    expect(find.text('TIME'), findsOneWidget);
    expect(find.byTooltip('Reset timer'), findsOneWidget);
    expect(
      cameraService.sessions.last.lockedOrientations,
      everyElement(DeviceOrientation.portraitUp),
    );

    expect(find.byTooltip('Mute voice'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);

    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Plank Camera Setup'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hide setup tip'));
    await tester.pumpAndSettle();
    expect(find.text('Guide'), findsNothing);

    await tester.tap(find.byTooltip('Mute voice'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Unmute voice'), findsOneWidget);

    expect(find.textContaining('Align(S-H-A):'), findsNothing);
    await tester.tap(find.byTooltip('Show debug overlay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Align(S-H-A):'), findsOneWidget);
    expect(find.textContaining('Conf L'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide debug overlay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Align(S-H-A):'), findsNothing);

    await tester.ensureVisible(find.text('Lunges'));
    await tester.tap(find.text('Lunges'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('lunges-rep-count')), findsOneWidget);
    expect(find.text('Full body (side view)'), findsOneWidget);
    expect(find.text('Torso upright'), findsOneWidget);
    expect(find.text('Front knee over ankle'), findsOneWidget);
    expect(find.text('Back knee going down'), findsOneWidget);
    expect(find.textContaining('Knee --°'), findsOneWidget);
    expect(find.text('Guide'), findsOneWidget);
    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Lunges Camera Setup'), findsOneWidget);
    expect(find.textContaining('2–3 meters away'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Jumping Jacks'));
    await tester.tap(find.text('Jumping Jacks'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('jumpingJacks-rep-count')),
      findsOneWidget,
    );
    expect(find.text('Full body (front view)'), findsOneWidget);
    expect(find.text('Arms & legs visible'), findsOneWidget);
    expect(find.text('Space around body'), findsOneWidget);
    expect(find.textContaining('Spread'), findsOneWidget);
    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Jumping Jacks Camera Setup'), findsOneWidget);
    expect(find.textContaining('space on both sides'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('High Knees'));
    await tester.tap(find.text('High Knees'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('highKnees-rep-count')), findsOneWidget);
    expect(find.text('Full body in frame'), findsOneWidget);
    expect(find.text('Both legs visible'), findsOneWidget);
    expect(find.text('Standing straight'), findsOneWidget);
    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('High Knees Camera Setup'), findsOneWidget);
    expect(find.textContaining('2–3 meters away'), findsOneWidget);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Mountain Climbers'));
    await tester.tap(find.text('Mountain Climbers'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('mountainClimbers-rep-count')),
      findsOneWidget,
    );
    expect(find.text('Full body (side view)'), findsOneWidget);
    expect(find.text('Shoulders above wrists'), findsOneWidget);
    expect(find.text('Body straight'), findsOneWidget);
    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Mountain Climbers Camera Setup'), findsOneWidget);
    expect(find.textContaining('floor level or slightly raised'), findsOneWidget);
    await tester.ensureVisible(find.text('Got it'));
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
  });

  testWidgets('Push-up setup sheet scrolls cleanly without overflow on short screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final permissionRepo = FakeCameraPermissionRepository(
      status: CameraPermissionState.granted,
    );
    final cameraService = FakeCameraService();

    await tester.pumpWidget(
      buildTestApp(
        permissionRepo: permissionRepo,
        cameraService: cameraService,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Push-up'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();

    expect(find.text('Push-up Camera Setup'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.scrollUntilVisible(
      find.text('Got it'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Got it'), findsOneWidget);
    expect(
      find.textContaining('2–3 meters back'),
      findsOneWidget,
    );
  });
}
