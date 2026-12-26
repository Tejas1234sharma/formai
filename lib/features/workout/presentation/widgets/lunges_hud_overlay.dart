import 'package:material_ui/material_ui.dart';

import '../../domain/entities/lunges_state.dart';
import 'rep_hud_overlay.dart';

/// Compact live HUD overlay showing lunges rep count, depth/state cue, front
/// knee angle readout, and a reset button over the camera preview.
class LungesHudOverlay extends StatelessWidget {
  const LungesHudOverlay({
    required this.snapshot,
    required this.onReset,
    super.key,
  });

  final LungesSnapshot snapshot;
  final VoidCallback onReset;

  Color _accentColor(LungesFeedback feedback) {
    return switch (feedback) {
      LungesFeedback.goodDepth ||
      LungesFeedback.repCounted => const Color(0xFF00E5C4),
      LungesFeedback.goDeeper ||
      LungesFeedback.notInPosition => Colors.amber,
      LungesFeedback.ready || LungesFeedback.noPerson => Colors.white70,
    };
  }

  @override
  Widget build(BuildContext context) {
    return RepHudOverlay(
      repCountKey: const ValueKey('lunges-rep-count'),
      repCount: snapshot.repCount,
      feedbackLabel: snapshot.feedback.label,
      phaseLabel: snapshot.phase.label,
      angleLabel: 'Knee',
      angleDegrees: snapshot.frontKneeAngle,
      accentColor: _accentColor(snapshot.feedback),
      onReset: onReset,
    );
  }
}
