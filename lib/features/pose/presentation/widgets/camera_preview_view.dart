import 'package:material_ui/material_ui.dart';

import '../../data/datasources/camera_service.dart';
import '../../domain/entities/camera_lens.dart';

/// Full-screen live camera preview with minimal back and camera-switch controls.
class CameraPreviewView extends StatelessWidget {
  const CameraPreviewView({
    required this.session,
    required this.activeLens,
    required this.canSwitchCamera,
    required this.isSwitching,
    required this.onSwitchCamera,
    required this.onBack,
    super.key,
  });

  final CameraSession session;
  final CameraLens activeLens;
  final bool canSwitchCamera;
  final bool isSwitching;
  final VoidCallback onSwitchCamera;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final isPortrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    final rawRatio = session.aspectRatio > 0 ? session.aspectRatio : 1.0;
    final displayRatio = isPortrait ? 1 / rawRatio : rawRatio;

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final previewWidth = constraints.maxWidth > 0
                  ? constraints.maxWidth
                  : 360.0;
              final previewHeight = previewWidth / displayRatio;

              return ClipRect(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: previewWidth,
                    height: previewHeight,
                    child: session.buildPreview(),
                  ),
                ),
              );
            },
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _OverlayCircleButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: onBack,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Text(
                            '${activeLens.label} Camera',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const Spacer(),
                  if (canSwitchCamera)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _OverlayCircleButton(
                        icon: Icons.cameraswitch_outlined,
                        tooltip: 'Switch camera',
                        size: 60,
                        iconSize: 28,
                        onPressed: isSwitching ? null : onSwitchCamera,
                        isLoading: isSwitching,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OverlayCircleButton extends StatelessWidget {
  const _OverlayCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 48,
    this.iconSize = 24,
    this.isLoading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          onPressed: onPressed,
          tooltip: tooltip,
          color: Colors.white,
          icon: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, size: iconSize),
        ),
      ),
    );
  }
}
