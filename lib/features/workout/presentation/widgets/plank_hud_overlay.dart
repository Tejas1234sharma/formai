import 'package:material_ui/material_ui.dart';

import '../../domain/entities/plank_state.dart';

/// Compact live HUD overlay showing plank hold timer, form alignment cue,
/// angle deviation readout, and a reset button over the camera preview.
class PlankHudOverlay extends StatelessWidget {
  const PlankHudOverlay({
    required this.snapshot,
    required this.onReset,
    super.key,
  });

  final PlankSnapshot snapshot;
  final VoidCallback onReset;

  Color _accentColor(PlankFeedback feedback) {
    return switch (feedback) {
      PlankFeedback.goodForm => const Color(0xFF00E5C4),
      PlankFeedback.hipsTooHigh ||
      PlankFeedback.hipsTooLow ||
      PlankFeedback.notInPosition => Colors.amber,
      PlankFeedback.ready || PlankFeedback.noPerson => Colors.white70,
    };
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor(snapshot.feedback);
    final statusLabel = snapshot.isRunning ? 'Active' : 'Paused';
    final angleText = snapshot.alignmentAngle == null
        ? '--°'
        : '${snapshot.alignmentAngle!.toStringAsFixed(0)}°';
    final deviationText = snapshot.deviationDegrees == null
        ? ''
        : ' (${snapshot.deviationDegrees!.toStringAsFixed(0)}° off)';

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
                _formatDuration(snapshot.elapsed),
                key: const ValueKey('plank-timer'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  height: 1.0,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: snapshot.isRunning
                          ? const Color(0xFF00E5C4)
                          : Colors.white38,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    'TIME',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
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
                  '$statusLabel · Body $angleText$deviationText',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onReset,
            tooltip: 'Reset timer',
            color: Colors.white,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }
}
