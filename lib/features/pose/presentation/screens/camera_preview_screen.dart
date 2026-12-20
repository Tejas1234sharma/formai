import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../../workout/presentation/providers/plank_tracker_controller.dart';
import '../../../workout/presentation/providers/push_up_tracker_controller.dart';
import '../../../workout/presentation/providers/squat_tracker_controller.dart';
import '../../../workout/presentation/providers/voice_coaching_controller.dart';
import '../../../workout/presentation/widgets/exercise_selector.dart';
import '../../../workout/presentation/widgets/plank_hud_overlay.dart';
import '../../../workout/presentation/widgets/push_up_hud_overlay.dart';
import '../../../workout/presentation/widgets/squat_hud_overlay.dart';
import '../providers/camera_preview_controller.dart';
import '../providers/camera_preview_state.dart';
import '../providers/pose_detection_controller.dart';
import '../widgets/camera_error_view.dart';
import '../widgets/camera_permission_explanation_view.dart';
import '../widgets/camera_preview_view.dart';

/// Full-screen camera preview route with real-time on-device pose overlay.
class CameraPreviewScreen extends ConsumerStatefulWidget {
  const CameraPreviewScreen({super.key});

  @override
  ConsumerState<CameraPreviewScreen> createState() =>
      _CameraPreviewScreenState();
}

class _CameraPreviewScreenState extends ConsumerState<CameraPreviewScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final cameraController = ref.read(cameraPreviewControllerProvider.notifier);
    final poseController = ref.read(poseDetectionControllerProvider.notifier);
    final voiceController = ref.read(voiceCoachingControllerProvider.notifier);
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        voiceController.stopSpeaking();
        unawaited(poseController.detachSession());
        unawaited(cameraController.pauseCamera());
      case AppLifecycleState.resumed:
        unawaited(cameraController.resumeCamera());
    }
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.goNamed(AppRoutes.workoutName);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cameraPreviewControllerProvider, (previous, next) {
      final poseController = ref.read(poseDetectionControllerProvider.notifier);
      if (next is CameraReady) {
        unawaited(poseController.attachSession(next.session));
      } else if (previous is CameraReady) {
        unawaited(poseController.detachSession());
      }
    });

    ref.listen(selectedExerciseProvider, (previous, next) {
      if (previous != null && previous != next) {
        ref.read(voiceCoachingControllerProvider.notifier).onExerciseChanged();
      }
    });

    ref.listen(poseDetectionControllerProvider.select((s) => s.pose), (
      previous,
      next,
    ) {
      final selected = ref.read(selectedExerciseProvider);
      final voiceController = ref.read(
        voiceCoachingControllerProvider.notifier,
      );
      switch (selected) {
        case WorkoutExercise.squat:
          ref.read(squatTrackerControllerProvider.notifier).updatePose(next);
          voiceController.onSquatUpdate(
            ref.read(squatTrackerControllerProvider),
          );
        case WorkoutExercise.pushUp:
          ref.read(pushUpTrackerControllerProvider.notifier).updatePose(next);
          voiceController.onPushUpUpdate(
            ref.read(pushUpTrackerControllerProvider),
          );
        case WorkoutExercise.plank:
          ref.read(plankTrackerControllerProvider.notifier).updatePose(next);
          voiceController.onPlankUpdate(
            ref.read(plankTrackerControllerProvider),
          );
      }
    });

    final cameraState = ref.watch(cameraPreviewControllerProvider);
    final poseState = ref.watch(poseDetectionControllerProvider);
    final selectedExercise = ref.watch(selectedExerciseProvider);
    final squatState = ref.watch(squatTrackerControllerProvider);
    final pushUpState = ref.watch(pushUpTrackerControllerProvider);
    final plankState = ref.watch(plankTrackerControllerProvider);
    final isMuted = ref.watch(voiceCoachingControllerProvider);
    final controller = ref.read(cameraPreviewControllerProvider.notifier);
    final selectedExerciseController = ref.read(
      selectedExerciseProvider.notifier,
    );
    final squatController = ref.read(squatTrackerControllerProvider.notifier);
    final pushUpController = ref.read(pushUpTrackerControllerProvider.notifier);
    final plankController = ref.read(plankTrackerControllerProvider.notifier);
    final voiceController = ref.read(voiceCoachingControllerProvider.notifier);

    return Scaffold(
      body: switch (cameraState) {
        CameraCheckingPermission() => const Center(
          child: CircularProgressIndicator(),
        ),
        CameraInitializing() => const ColoredBox(
          color: Colors.black,
          child: Center(child: CircularProgressIndicator(color: Colors.white)),
        ),
        CameraPermissionExplanation() => CameraPermissionExplanationView(
          onContinue: () => unawaited(controller.requestCameraPermission()),
          onCancel: _handleBack,
        ),
        CameraPermissionDenied(
          :final isPermanentlyDenied,
          :final isRestricted,
        ) =>
          CameraErrorView(
            icon: Icons.no_photography_outlined,
            title: isRestricted
                ? 'Camera access restricted'
                : isPermanentlyDenied
                ? 'Camera permission disabled'
                : 'Camera permission needed',
            message: isRestricted
                ? 'Camera access is restricted by device settings or parental controls.'
                : isPermanentlyDenied
                ? 'Please enable camera permission in app settings to use FormAI.'
                : 'FormAI requires camera access to display your live workout preview.',
            primaryLabel: isPermanentlyDenied || isRestricted
                ? 'Open Settings'
                : 'Try Again',
            onPrimaryPressed: () => unawaited(
              isPermanentlyDenied || isRestricted
                  ? controller.openAppSettings()
                  : controller.requestCameraPermission(),
            ),
            onBack: _handleBack,
          ),
        CameraReady(
          :final session,
          :final activeLens,
          :final canSwitchCamera,
          :final isSwitching,
        ) =>
          CameraPreviewView(
            session: session,
            activeLens: activeLens,
            canSwitchCamera: canSwitchCamera,
            isSwitching: isSwitching,
            onSwitchCamera: () => unawaited(controller.switchCamera()),
            onBack: _handleBack,
            pose: poseState.pose,
            fps: poseState.fps,
            targetFps: poseState.targetFps,
            isMuted: isMuted,
            onToggleMute: voiceController.toggleMute,
            bottomHud: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ExerciseSelector(
                  selected: selectedExercise,
                  onSelected: selectedExerciseController.select,
                ),
                const SizedBox(height: 10),
                switch (selectedExercise) {
                  WorkoutExercise.squat => SquatHudOverlay(
                    snapshot: squatState,
                    onReset: () {
                      squatController.reset();
                      voiceController.onReset(WorkoutExercise.squat);
                    },
                  ),
                  WorkoutExercise.pushUp => PushUpHudOverlay(
                    snapshot: pushUpState,
                    onReset: () {
                      pushUpController.reset();
                      voiceController.onReset(WorkoutExercise.pushUp);
                    },
                  ),
                  WorkoutExercise.plank => PlankHudOverlay(
                    snapshot: plankState,
                    onReset: () {
                      plankController.reset();
                      voiceController.onReset(WorkoutExercise.plank);
                    },
                  ),
                },
              ],
            ),
          ),
        CameraPreviewError(:final message) => CameraErrorView(
          icon: Icons.error_outline,
          title: 'Camera unavailable',
          message: message,
          primaryLabel: 'Try Again',
          onPrimaryPressed: () => unawaited(controller.retry()),
          onBack: _handleBack,
        ),
      },
    );
  }
}
