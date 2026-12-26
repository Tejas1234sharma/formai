import 'package:material_ui/material_ui.dart';

import '../../../pose/domain/entities/body_side.dart';
import '../../domain/entities/mountain_climbers_state.dart';

/// Compact live HUD overlay showing alternating mountain climbers count, cue
/// pill, active leg / knee angle readout, and reset button.
class MountainClimbersHudOverlay extends StatelessWidget {
  const MountainClimbersHudOverlay({
    required this.snapshot,
    required this.onReset,
    super.key,
  });

  final MountainClimbersSnapshot snapshot;
  final VoidCallback onReset;

  Color _accentColor(MountainClimbersFeedback feedback) {
    return switch (feedback) {
      MountainClimbersFeedback.goodForm ||
      MountainClimbersFeedback.repCounted => const Color(0xFF00E5C4),
      MountainClimbersFeedback.kneeToChest ||
      MountainClimbersFeedback.notInPosition => Colors.amber,
      MountainClimbersFeedback.ready ||
      MountainClimbersFeedback.noPerson => Colors.white70,
    };
  }

  @override
  Widget build(BuildContext context) {
    final accentColor = _accentColor(snapshot.feedback);
    final lastLegText = switch (snapshot.lastLeg) {
      BodySide.left => 'Left drive',
      BodySide.right => 'Right drive',
      null => 'Alternating',
    };
    final angle = switch (snapshot.lastLeg) {
      BodySide.left => snapshot.leftKneeAngle ?? snapshot.rightKneeAngle,
      BodySide.right => snapshot.rightKneeAngle ?? snapshot.leftKneeAngle,
      null => snapshot.leftKneeAngle ?? snapshot.rightKneeAngle,
    };
    final angleText = angle == null ? '--°' : '${angle.toStringAsFixed(0)}°';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${snapshot.repCount}',
                key: const ValueKey('mountainClimbers-rep-count'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 40,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'REPS',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Text(
                    snapshot.feedback.label,
                    style: TextStyle(
                      color: accentColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$lastLegText · Knee $angleText',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onReset,
            tooltip: 'Reset reps',
            color: Colors.white,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}
