import 'package:material_ui/material_ui.dart';

import '../../domain/entities/mountain_climbers_form_check.dart';

/// Live form-check checklist displayed during `checkingForm` before mountain
/// climbers counting starts.
class MountainClimbersFormChecklistOverlay extends StatelessWidget {
  const MountainClimbersFormChecklistOverlay({
    required this.formCheck,
    required this.holdProgress,
    super.key,
  });

  final MountainClimbersFormCheckResult formCheck;
  final double holdProgress;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final item in formCheck.checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Icon(
                    item.passed ? Icons.check_circle : Icons.cancel,
                    size: 16,
                    color: item.passed
                        ? const Color(0xFF00E5C4)
                        : Colors.amber,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    item.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (!item.passed && item.cue != null) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.cue!,
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (holdProgress > 0) ...[
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: holdProgress.clamp(0.0, 1.0),
                minHeight: 5,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF00E5C4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Big countdown display overlaid during `readyCountdown` (`3`, `2`, `1`).
class MountainClimbersCountdownOverlay extends StatelessWidget {
  const MountainClimbersCountdownOverlay({required this.seconds, super.key});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFF00E5C4), width: 3),
      ),
      alignment: Alignment.center,
      child: Text(
        '$seconds',
        key: const ValueKey('mountainClimbers-countdown'),
        style: const TextStyle(
          color: Color(0xFF00E5C4),
          fontSize: 56,
          fontWeight: FontWeight.w800,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
