import 'package:material_ui/material_ui.dart';

import '../../domain/entities/push_up_state.dart';
import 'rep_hud_overlay.dart';

/// Compact live HUD overlay showing push-up rep count, depth/state cue, elbow
/// angle readout, and a reset button over the camera preview.
class PushUpHudOverlay extends StatelessWidget {
  const PushUpHudOverlay({
    required this.snapshot,
    required this.onReset,
    super.key,
  });

  final PushUpSnapshot snapshot;
  final VoidCallback onReset;

  Color _accentColor(PushUpFeedback feedback) {
    return switch (feedback) {
      PushUpFeedback.goodDepth ||
      PushUpFeedback.repCounted => const Color(0xFF00E5C4),
      PushUpFeedback.goLower ||
      PushUpFeedback.notInPosition ||
      PushUpFeedback.lowConfidence => Colors.amber,
      PushUpFeedback.ready || PushUpFeedback.noPerson => Colors.white70,
    };
  }

  @override
  Widget build(BuildContext context) {
    return RepHudOverlay(
      repCountKey: const ValueKey('pushUp-rep-count'),
      repCount: snapshot.repCount,
      feedbackLabel: snapshot.feedback.label,
      phaseLabel: snapshot.phase.label,
      angleLabel: 'Elbow',
      angleDegrees: snapshot.elbowAngle,
      accentColor: _accentColor(snapshot.feedback),
      onReset: onReset,
    );
  }
}
