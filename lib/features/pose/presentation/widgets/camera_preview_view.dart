import 'package:material_ui/material_ui.dart';

import '../../data/datasources/camera_service.dart';
import '../../domain/entities/camera_lens.dart';
import '../../domain/entities/pose_detection_result.dart';
import 'pose_skeleton_painter.dart';

/// Full-screen live camera preview with skeleton overlay, FPS badge, and
/// minimal back / camera-switch controls.
class CameraPreviewView extends StatelessWidget {
  const CameraPreviewView({
    required this.session,
    required this.activeLens,
    required this.canSwitchCamera,
    required this.isSwitching,
    required this.onSwitchCamera,
    required this.onBack,
    this.pose,
    this.fps = 0,
    this.targetFps = 18,
    this.bottomHud,
    this.centerOverlay,
    this.exerciseSelector,
    this.topBanner,
    this.debugOverlay,
    this.isDebugEnabled = false,
    this.onToggleDebug,
    this.isMuted = false,
    this.onToggleMute,
    this.onFinish,
    super.key,
  });

  final CameraSession session;
  final CameraLens activeLens;
  final bool canSwitchCamera;
  final bool isSwitching;
  final VoidCallback onSwitchCamera;
  final VoidCallback onBack;
  final PoseDetectionResult? pose;
  final double fps;
  final int targetFps;
  final Widget? bottomHud;
  final Widget? centerOverlay;
  final Widget? exerciseSelector;
  final Widget? topBanner;
  final Widget? debugOverlay;
  final bool isDebugEnabled;
  final VoidCallback? onToggleDebug;
  final bool isMuted;
  final VoidCallback? onToggleMute;
  final VoidCallback? onFinish;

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
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: PoseSkeletonPainter(pose: pose)),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 16,
                vertical: isPortrait ? 16 : 8,
              ),
              child: isPortrait
                  ? _buildPortraitControls()
                  : _buildLandscapeControls(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitControls() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _OverlayCircleButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              onPressed: onBack,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: DecoratedBox(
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onToggleDebug != null) ...[
                  _OverlayCircleButton(
                    icon: isDebugEnabled
                        ? Icons.bug_report
                        : Icons.bug_report_outlined,
                    tooltip: isDebugEnabled
                        ? 'Hide debug overlay'
                        : 'Show debug overlay',
                    size: 36,
                    iconSize: 18,
                    onPressed: onToggleDebug,
                  ),
                  const SizedBox(width: 6),
                ],
                _FpsBadge(fps: fps, targetFps: targetFps),
              ],
            ),
          ],
        ),
        if (topBanner != null) ...[
          const SizedBox(height: 10),
          topBanner!,
        ],
        if (isDebugEnabled && debugOverlay != null) ...[
          const SizedBox(height: 8),
          debugOverlay!,
        ],
        const Spacer(),
        if (centerOverlay != null) ...[
          Flexible(
            flex: 3,
            child: SingleChildScrollView(child: centerOverlay!),
          ),
          const SizedBox(height: 10),
        ],
        if (exerciseSelector != null) ...[
          exerciseSelector!,
          const SizedBox(height: 10),
        ],
        if (bottomHud != null) ...[
          bottomHud!,
          const SizedBox(height: 12),
        ],
        if (canSwitchCamera || onToggleMute != null || onFinish != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _buildActionButtons(spacing: 16, buttonSize: 52),
          ),
      ],
    );
  }

  Widget _buildLandscapeControls() {
    return Column(
      children: [
        Row(
          children: [
            _OverlayCircleButton(
              icon: Icons.arrow_back,
              tooltip: 'Back',
              size: 42,
              iconSize: 22,
              onPressed: onBack,
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Text(
                  '${activeLens.label} Camera',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (exerciseSelector != null)
              Flexible(
                child: Center(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: exerciseSelector!,
                  ),
                ),
              )
            else
              const Spacer(),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onToggleDebug != null) ...[
                  _OverlayCircleButton(
                    icon: isDebugEnabled
                        ? Icons.bug_report
                        : Icons.bug_report_outlined,
                    tooltip: isDebugEnabled
                        ? 'Hide debug overlay'
                        : 'Show debug overlay',
                    size: 36,
                    iconSize: 18,
                    onPressed: onToggleDebug,
                  ),
                  const SizedBox(width: 6),
                ],
                _FpsBadge(fps: fps, targetFps: targetFps),
              ],
            ),
          ],
        ),
        if (topBanner != null) ...[
          const SizedBox(height: 6),
          topBanner!,
        ],
        if (isDebugEnabled && debugOverlay != null) ...[
          const SizedBox(height: 6),
          debugOverlay!,
        ],
        const Spacer(),
        if (centerOverlay != null) ...[
          centerOverlay!,
          const SizedBox(height: 6),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (bottomHud != null)
              Expanded(child: bottomHud!)
            else
              const Spacer(),
            if (canSwitchCamera || onToggleMute != null || onFinish != null) ...[
              const SizedBox(width: 12),
              _buildActionButtons(spacing: 10, buttonSize: 46),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons({
    required double spacing,
    required double buttonSize,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (canSwitchCamera)
          _OverlayCircleButton(
            icon: Icons.cameraswitch_outlined,
            tooltip: 'Switch camera',
            size: buttonSize,
            iconSize: buttonSize * 0.48,
            onPressed: isSwitching ? null : onSwitchCamera,
            isLoading: isSwitching,
          ),
        if (onFinish != null) ...[
          if (canSwitchCamera) SizedBox(width: spacing),
          FilledButton.icon(
            onPressed: onFinish,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF00E5C4),
              foregroundColor: Colors.black,
              padding: EdgeInsets.symmetric(
                horizontal: buttonSize >= 50 ? 20 : 14,
                vertical: buttonSize >= 50 ? 14 : 11,
              ),
            ),
            icon: const Icon(Icons.check, size: 20),
            label: const Text(
              'Finish',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
        if (onToggleMute != null) ...[
          if (canSwitchCamera || onFinish != null) SizedBox(width: spacing),
          _OverlayCircleButton(
            icon: isMuted
                ? Icons.volume_off_outlined
                : Icons.volume_up_outlined,
            tooltip: isMuted ? 'Unmute voice' : 'Mute voice',
            size: buttonSize,
            iconSize: buttonSize * 0.48,
            onPressed: onToggleMute,
          ),
        ],
      ],
    );
  }
}

class _FpsBadge extends StatelessWidget {
  const _FpsBadge({required this.fps, required this.targetFps});

  final double fps;
  final int targetFps;

  @override
  Widget build(BuildContext context) {
    final isSmooth = fps >= 12;
    final indicatorColor = fps == 0
        ? Colors.grey
        : isSmooth
        ? const Color(0xFF00E5C4)
        : Colors.amber;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: indicatorColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${fps.toStringAsFixed(0)}/$targetFps FPS',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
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
