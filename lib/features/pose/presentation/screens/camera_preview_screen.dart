import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../history/domain/entities/workout_session_record.dart';
import '../../../history/presentation/providers/history_providers.dart';
import '../../../profile/domain/usecases/calorie_calculator.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../workout/domain/entities/high_knees_form_check.dart';
import '../../../workout/domain/entities/jumping_jacks_form_check.dart';
import '../../../workout/domain/entities/lunges_form_check.dart';
import '../../../workout/domain/entities/mountain_climbers_form_check.dart';
import '../../../workout/domain/entities/push_up_form_check.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../../workout/presentation/providers/high_knees_tracker_controller.dart';
import '../../../workout/presentation/providers/jumping_jacks_tracker_controller.dart';
import '../../../workout/presentation/providers/lunges_tracker_controller.dart';
import '../../../workout/presentation/providers/mountain_climbers_tracker_controller.dart';
import '../../../workout/presentation/providers/plank_tracker_controller.dart';
import '../../../workout/presentation/providers/push_up_tracker_controller.dart';
import '../../../workout/presentation/providers/squat_tracker_controller.dart';
import '../../../workout/presentation/providers/voice_coaching_controller.dart';
import '../../../workout/presentation/widgets/exercise_selector.dart';
import '../../../workout/presentation/widgets/high_knees_form_checklist_overlay.dart';
import '../../../workout/presentation/widgets/high_knees_hud_overlay.dart';
import '../../../workout/presentation/widgets/jumping_jacks_form_checklist_overlay.dart';
import '../../../workout/presentation/widgets/jumping_jacks_hud_overlay.dart';
import '../../../workout/presentation/widgets/lunges_form_checklist_overlay.dart';
import '../../../workout/presentation/widgets/lunges_hud_overlay.dart';
import '../../../workout/presentation/widgets/mountain_climbers_form_checklist_overlay.dart';
import '../../../workout/presentation/widgets/mountain_climbers_hud_overlay.dart';
import '../../../workout/presentation/widgets/plank_hud_overlay.dart';
import '../../../workout/presentation/widgets/pose_setup_tutorial.dart';
import '../../../workout/presentation/widgets/push_up_debug_overlay.dart';
import '../../../workout/presentation/widgets/push_up_form_checklist_overlay.dart';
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
  DateTime _sessionStartedAt = DateTime.now();
  bool _showSetupBanner = true;
  bool _showDebugOverlay = false;

  @override
  void initState() {
    super.initState();
    _sessionStartedAt = DateTime.now();
    WidgetsBinding.instance.addObserver(this);
    unawaited(
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    );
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

  Future<void> _handleFinishSession() async {
    final selected = ref.read(selectedExerciseProvider);
    final voiceController = ref.read(voiceCoachingControllerProvider.notifier);
    voiceController.stopSpeaking();

    final endedAt = DateTime.now();
    final sessionDuration = endedAt.isAfter(_sessionStartedAt)
        ? endedAt.difference(_sessionStartedAt)
        : Duration.zero;

    int reps = 0;
    Duration plankDuration = Duration.zero;
    String summaryText;

    switch (selected) {
      case WorkoutExercise.squat:
        reps = ref.read(squatTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
      case WorkoutExercise.pushUp:
        reps = ref.read(pushUpTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
      case WorkoutExercise.plank:
        plankDuration = ref.read(plankTrackerControllerProvider).elapsed;
        final totalSeconds = plankDuration.inSeconds;
        final mm = (totalSeconds ~/ 60).toString().padLeft(2, '0');
        final ss = (totalSeconds % 60).toString().padLeft(2, '0');
        summaryText = '$mm:$ss hold';
      case WorkoutExercise.lunges:
        reps = ref.read(lungesTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
      case WorkoutExercise.jumpingJacks:
        reps = ref.read(jumpingJacksTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
      case WorkoutExercise.highKnees:
        reps = ref.read(highKneesTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
      case WorkoutExercise.mountainClimbers:
        reps = ref.read(mountainClimbersTrackerControllerProvider).repCount;
        summaryText = '$reps ${reps == 1 ? 'rep' : 'reps'}';
    }

    final hasActivity = selected == WorkoutExercise.plank
        ? plankDuration > Duration.zero
        : reps > 0;

    if (!hasActivity) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete at least 1 rep or hold a plank to save.'),
        ),
      );
      return;
    }

    final profileRepo = ref.read(profileRepositoryProvider);
    final historyRepo = ref.read(workoutHistoryRepositoryProvider);
    final profile = await profileRepo.getProfile();
    final calorieEstimate = CalorieCalculator.calculate(
      exercise: selected,
      weightKg: profile?.weightKg,
      sessionDuration: sessionDuration,
      plankDuration: plankDuration,
      reps: reps,
    );
    final caloriesText = CalorieCalculator.format(
      calorieEstimate.calories,
      estimated: calorieEstimate.usedDefaultWeight,
    );

    await historyRepo.saveSession(
      NewWorkoutSession(
        exercise: selected,
        startedAt: _sessionStartedAt,
        endedAt: endedAt,
        reps: reps,
        plankDuration: plankDuration,
        sessionDuration: sessionDuration,
        caloriesBurned: calorieEstimate.calories,
        caloriesEstimated: calorieEstimate.usedDefaultWeight,
      ),
    );
    // Fire-and-forget cloud sync after finishing a workout.
    unawaited(ref.read(syncControllerProvider.notifier).syncNow());

    switch (selected) {
      case WorkoutExercise.squat:
        ref.read(squatTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.pushUp:
        ref.read(pushUpTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.plank:
        ref.read(plankTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.lunges:
        ref.read(lungesTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.jumpingJacks:
        ref.read(jumpingJacksTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.highKnees:
        ref.read(highKneesTrackerControllerProvider.notifier).reset();
      case WorkoutExercise.mountainClimbers:
        ref.read(mountainClimbersTrackerControllerProvider.notifier).reset();
    }
    voiceController.onReset(selected);
    _sessionStartedAt = DateTime.now();

    if (!mounted) return;
    final totalSessionSec = sessionDuration.inSeconds;
    final durText =
        '${(totalSessionSec ~/ 60).toString().padLeft(2, '0')}:${(totalSessionSec % 60).toString().padLeft(2, '0')}';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Session saved'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Exercise: ${selected.label}'),
            const SizedBox(height: 6),
            Text('Result: $summaryText'),
            const SizedBox(height: 6),
            Text('Duration: $durText'),
            const SizedBox(height: 6),
            Text('Calories: $caloriesText'),
            if (calorieEstimate.usedDefaultWeight) ...[
              const SizedBox(height: 6),
              Text(
                'Estimated using default 70 kg weight. Set your weight in Profile for better accuracy.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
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
        unawaited(
          next.session
              .lockOrientation(DeviceOrientation.portraitUp)
              .then((_) => poseController.attachSession(next.session)),
        );
      } else if (previous is CameraReady) {
        unawaited(poseController.detachSession());
      }
    });

    ref.listen(selectedExerciseProvider, (previous, next) {
      if (previous != null && previous != next) {
        _sessionStartedAt = DateTime.now();
        setState(() => _showSetupBanner = true);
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
        case WorkoutExercise.lunges:
          ref.read(lungesTrackerControllerProvider.notifier).updatePose(next);
          voiceController.onLungesUpdate(
            ref.read(lungesTrackerControllerProvider),
          );
        case WorkoutExercise.jumpingJacks:
          ref
              .read(jumpingJacksTrackerControllerProvider.notifier)
              .updatePose(next);
          voiceController.onJumpingJacksUpdate(
            ref.read(jumpingJacksTrackerControllerProvider),
          );
        case WorkoutExercise.highKnees:
          ref
              .read(highKneesTrackerControllerProvider.notifier)
              .updatePose(next);
          voiceController.onHighKneesUpdate(
            ref.read(highKneesTrackerControllerProvider),
          );
        case WorkoutExercise.mountainClimbers:
          ref
              .read(mountainClimbersTrackerControllerProvider.notifier)
              .updatePose(next);
          voiceController.onMountainClimbersUpdate(
            ref.read(mountainClimbersTrackerControllerProvider),
          );
      }
    });

    final cameraState = ref.watch(cameraPreviewControllerProvider);
    final poseState = ref.watch(poseDetectionControllerProvider);
    final selectedExercise = ref.watch(selectedExerciseProvider);
    final squatState = ref.watch(squatTrackerControllerProvider);
    final pushUpState = ref.watch(pushUpTrackerControllerProvider);
    final plankState = ref.watch(plankTrackerControllerProvider);
    final lungesState = ref.watch(lungesTrackerControllerProvider);
    final jumpingJacksState = ref.watch(jumpingJacksTrackerControllerProvider);
    final highKneesState = ref.watch(highKneesTrackerControllerProvider);
    final mountainClimbersState = ref.watch(
      mountainClimbersTrackerControllerProvider,
    );
    final isMuted = ref.watch(voiceCoachingControllerProvider);
    final controller = ref.read(cameraPreviewControllerProvider.notifier);
    final selectedExerciseController = ref.read(
      selectedExerciseProvider.notifier,
    );
    final squatController = ref.read(squatTrackerControllerProvider.notifier);
    final pushUpController = ref.read(pushUpTrackerControllerProvider.notifier);
    final plankController = ref.read(plankTrackerControllerProvider.notifier);
    final lungesController = ref.read(lungesTrackerControllerProvider.notifier);
    final jumpingJacksController = ref.read(
      jumpingJacksTrackerControllerProvider.notifier,
    );
    final highKneesController = ref.read(
      highKneesTrackerControllerProvider.notifier,
    );
    final mountainClimbersController = ref.read(
      mountainClimbersTrackerControllerProvider.notifier,
    );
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
                ? 'Please enable camera permission in app settings to use Kinetiq.'
                : 'Kinetiq requires camera access to display your live workout preview.',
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
            topBanner: _showSetupBanner
                ? PoseSetupTutorialBanner(
                    exercise: selectedExercise,
                    onDismiss: () => setState(() => _showSetupBanner = false),
                  )
                : null,
            debugOverlay: PushUpDebugOverlay(
              snapshot: pushUpState,
              fps: poseState.fps,
              targetFps: poseState.targetFps,
            ),
            isDebugEnabled: _showDebugOverlay,
            onToggleDebug: () =>
                setState(() => _showDebugOverlay = !_showDebugOverlay),
            isMuted: isMuted,
            onToggleMute: voiceController.toggleMute,
            onFinish: () => unawaited(_handleFinishSession()),
            exerciseSelector: ExerciseSelector(
              selected: selectedExercise,
              onSelected: selectedExerciseController.select,
            ),
            centerOverlay: switch (selectedExercise) {
              WorkoutExercise.pushUp => switch (pushUpState.setupPhase) {
                PushUpSetupPhase.checkingForm
                    when pushUpState.formCheck != null =>
                  PushUpFormChecklistOverlay(
                    formCheck: pushUpState.formCheck!,
                    holdProgress: pushUpState.holdProgress,
                  ),
                PushUpSetupPhase.readyCountdown
                    when pushUpState.countdownSeconds != null =>
                  PushUpCountdownOverlay(
                    seconds: pushUpState.countdownSeconds!,
                  ),
                _ => null,
              },
              WorkoutExercise.lunges => switch (lungesState.setupPhase) {
                LungesSetupPhase.checkingForm
                    when lungesState.formCheck != null =>
                  LungesFormChecklistOverlay(
                    formCheck: lungesState.formCheck!,
                    holdProgress: lungesState.holdProgress,
                  ),
                LungesSetupPhase.readyCountdown
                    when lungesState.countdownSeconds != null =>
                  LungesCountdownOverlay(
                    seconds: lungesState.countdownSeconds!,
                  ),
                _ => null,
              },
              WorkoutExercise.jumpingJacks => switch (jumpingJacksState
                  .setupPhase) {
                JumpingJacksSetupPhase.checkingForm
                    when jumpingJacksState.formCheck != null =>
                  JumpingJacksFormChecklistOverlay(
                    formCheck: jumpingJacksState.formCheck!,
                    holdProgress: jumpingJacksState.holdProgress,
                  ),
                JumpingJacksSetupPhase.readyCountdown
                    when jumpingJacksState.countdownSeconds != null =>
                  JumpingJacksCountdownOverlay(
                    seconds: jumpingJacksState.countdownSeconds!,
                  ),
                _ => null,
              },
              WorkoutExercise.highKnees => switch (highKneesState.setupPhase) {
                HighKneesSetupPhase.checkingForm
                    when highKneesState.formCheck != null =>
                  HighKneesFormChecklistOverlay(
                    formCheck: highKneesState.formCheck!,
                    holdProgress: highKneesState.holdProgress,
                  ),
                HighKneesSetupPhase.readyCountdown
                    when highKneesState.countdownSeconds != null =>
                  HighKneesCountdownOverlay(
                    seconds: highKneesState.countdownSeconds!,
                  ),
                _ => null,
              },
              WorkoutExercise.mountainClimbers => switch (mountainClimbersState
                  .setupPhase) {
                MountainClimbersSetupPhase.checkingForm
                    when mountainClimbersState.formCheck != null =>
                  MountainClimbersFormChecklistOverlay(
                    formCheck: mountainClimbersState.formCheck!,
                    holdProgress: mountainClimbersState.holdProgress,
                  ),
                MountainClimbersSetupPhase.readyCountdown
                    when mountainClimbersState.countdownSeconds != null =>
                  MountainClimbersCountdownOverlay(
                    seconds: mountainClimbersState.countdownSeconds!,
                  ),
                _ => null,
              },
              WorkoutExercise.squat || WorkoutExercise.plank => null,
            },
            bottomHud: switch (selectedExercise) {
              WorkoutExercise.squat => SquatHudOverlay(
                snapshot: squatState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  squatController.reset();
                  voiceController.onReset(WorkoutExercise.squat);
                },
              ),
              WorkoutExercise.pushUp => PushUpHudOverlay(
                snapshot: pushUpState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  pushUpController.reset();
                  voiceController.onReset(WorkoutExercise.pushUp);
                },
              ),
              WorkoutExercise.plank => PlankHudOverlay(
                snapshot: plankState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  plankController.reset();
                  voiceController.onReset(WorkoutExercise.plank);
                },
              ),
              WorkoutExercise.lunges => LungesHudOverlay(
                snapshot: lungesState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  lungesController.reset();
                  voiceController.onReset(WorkoutExercise.lunges);
                },
              ),
              WorkoutExercise.jumpingJacks => JumpingJacksHudOverlay(
                snapshot: jumpingJacksState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  jumpingJacksController.reset();
                  voiceController.onReset(WorkoutExercise.jumpingJacks);
                },
              ),
              WorkoutExercise.highKnees => HighKneesHudOverlay(
                snapshot: highKneesState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  highKneesController.reset();
                  voiceController.onReset(WorkoutExercise.highKnees);
                },
              ),
              WorkoutExercise.mountainClimbers => MountainClimbersHudOverlay(
                snapshot: mountainClimbersState,
                onReset: () {
                  _sessionStartedAt = DateTime.now();
                  mountainClimbersController.reset();
                  voiceController.onReset(WorkoutExercise.mountainClimbers);
                },
              ),
            },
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
