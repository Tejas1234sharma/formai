import 'package:material_ui/material_ui.dart';

/// Shared live HUD overlay showing rep count, cue pill, phase/angle readout,
/// and a reset button over the camera preview.
class RepHudOverlay extends StatelessWidget {
  const RepHudOverlay({
    required this.repCountKey,
    required this.repCount,
    required this.feedbackLabel,
    required this.phaseLabel,
    required this.angleLabel,
    required this.accentColor,
    required this.onReset,
    this.angleDegrees,
    super.key,
  });

  final Key repCountKey;
  final int repCount;
  final String feedbackLabel;
  final String phaseLabel;
  final String angleLabel;
  final double? angleDegrees;
  final Color accentColor;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final angleText = angleDegrees == null
        ? '--°'
        : '${angleDegrees!.toStringAsFixed(0)}°';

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
                '$repCount',
                key: repCountKey,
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
                    feedbackLabel,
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
                  '$phaseLabel · $angleLabel $angleText',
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
