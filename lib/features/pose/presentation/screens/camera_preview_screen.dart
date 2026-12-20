import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../providers/camera_preview_controller.dart';
import '../providers/camera_preview_state.dart';
import '../widgets/camera_error_view.dart';
import '../widgets/camera_permission_explanation_view.dart';
import '../widgets/camera_preview_view.dart';

/// Full-screen camera preview route (no pose detection yet).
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
    final controller = ref.read(cameraPreviewControllerProvider.notifier);
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(controller.pauseCamera());
      case AppLifecycleState.resumed:
        unawaited(controller.resumeCamera());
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
    final state = ref.watch(cameraPreviewControllerProvider);
    final controller = ref.read(cameraPreviewControllerProvider.notifier);

    return Scaffold(
      body: switch (state) {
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
