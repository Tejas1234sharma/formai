import 'package:material_ui/material_ui.dart';

import '../../domain/entities/squat_state.dart';
import 'rep_hud_overlay.dart';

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
      SquatFeedback.goDeeper ||
      SquatFeedback.notInPosition => Colors.amber,
      SquatFeedback.ready || SquatFeedback.noPerson => Colors.white70,
    };
  }

  @override
  Widget build(BuildContext context) {
    return RepHudOverlay(
      repCountKey: const ValueKey('squat-rep-count'),
      repCount: snapshot.repCount,
      feedbackLabel: snapshot.feedback.label,
      phaseLabel: snapshot.phase.label,
      angleLabel: 'Knee',
      angleDegrees: snapshot.kneeAngle,
      accentColor: _accentColor(snapshot.feedback),
      onReset: onReset,
    );
  }
}
