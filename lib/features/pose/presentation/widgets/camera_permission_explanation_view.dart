import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/gradient_button.dart';

/// Privacy-first explanation screen shown before requesting camera permission.
class CameraPermissionExplanationView extends StatelessWidget {
  const CameraPermissionExplanationView({
    required this.onContinue,
    required this.onCancel,
    super.key,
  });

  final VoidCallback onContinue;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: onCancel,
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
              ),
            ),
            const Spacer(),
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.videocam_outlined,
                size: 40,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Camera access for Kinetiq',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'Kinetiq needs your camera to show a live workout preview and check your exercise form.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            const _PrivacyPoint(
              icon: Icons.security_outlined,
              text: 'All processing runs on your device only.',
            ),
            const SizedBox(height: 12),
            const _PrivacyPoint(
              icon: Icons.cloud_off_outlined,
              text: 'Camera frames are never recorded or uploaded.',
            ),
            const SizedBox(height: 12),
            const _PrivacyPoint(
              icon: Icons.cameraswitch_outlined,
              text: 'You can switch between front and back cameras anytime.',
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: GradientButton(
                onPressed: onContinue,
                label: 'Allow Camera',
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: onCancel,
                child: const Text('Not Now'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyPoint extends StatelessWidget {
  const _PrivacyPoint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, color: colorScheme.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    );
  }
}
