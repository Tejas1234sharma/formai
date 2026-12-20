import 'package:material_ui/material_ui.dart';

import '../../domain/entities/squat_state.dart';

/// Compact live HUD overlay showing squat rep count, depth/state cue, knee
/// angle readout, and a reset button over the camera preview.
class SquatHudOverlay extends StatelessWidget {
  const SquatHudOverlay({
    required this.snapshot,
    required this.onReset,
    super.key,
  });

  final SquatSnapshot snapshot;
  final VoidCallback onReset;

  Color _accentColor(SquatFeedback feedback) {
    return switch (feedback) {
      SquatFeedback.goodDepth ||
      SquatFeedback.repCounted => const Color(0xFF00E5C4),
      SquatFeedback.goDeeper => Colors.amber,
      SquatFeedback.ready || SquatFeedback.noPerson => Colors.white70,
    };
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(snapshot.feedback);
    final angleText = snapshot.kneeAngle == null
        ? '--°'
        : '${snapshot.kneeAngle!.toStringAsFixed(0)}°';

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
                key: const ValueKey('squat-rep-count'),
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
                    color: accent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.7)),
                  ),
                  child: Text(
                    snapshot.feedback.label,
                    style: TextStyle(
                      color: accent,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${snapshot.phase.label} · $angleText',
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
