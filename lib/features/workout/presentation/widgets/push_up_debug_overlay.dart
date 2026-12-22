import 'package:material_ui/material_ui.dart';

import '../../domain/entities/push_up_state.dart';

/// Compact toggleable debug telemetry panel showing live push-up elbow angles,
/// alignment, per-landmark confidence, rep state, and detection FPS.
class PushUpDebugOverlay extends StatelessWidget {
  const PushUpDebugOverlay({
    required this.snapshot,
    required this.fps,
    required this.targetFps,
    super.key,
  });

  final PushUpSnapshot snapshot;
  final double fps;
  final int targetFps;

  String _deg(double? value) =>
      value == null ? '--' : '${value.toStringAsFixed(0)}°';

  String _conf(double? value) =>
      value == null ? '--' : value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final m = snapshot.debugMetrics ?? const PushUpDebugMetrics();
    const style = TextStyle(
      color: Colors.white,
      fontSize: 11,
      height: 1.35,
      fontFamily: 'monospace',
      fontFeatures: [FontFeature.tabularFigures()],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF00E5C4).withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'FPS: ${fps.toStringAsFixed(0)}/$targetFps  State: ${snapshot.phase.name}  Side: ${m.activeSide ?? "--"}',
            style: style.copyWith(color: const Color(0xFF00E5C4)),
          ),
          Text(
            'Elbow  L:${_deg(m.leftElbowAngle)}  R:${_deg(m.rightElbowAngle)}  Active:${_deg(snapshot.elbowAngle)}',
            style: style,
          ),
          Text(
            'Align(S-H-A): ${_deg(m.alignmentAngle)}  Min/Max: ${_deg(m.attemptMinElbow)} / ${_deg(m.attemptMaxElbow)}',
            style: style,
          ),
          Text(
            'Conf L  S:${_conf(m.leftShoulderConf)} E:${_conf(m.leftElbowConf)} W:${_conf(m.leftWristConf)} H:${_conf(m.leftHipConf)}',
            style: style,
          ),
          Text(
            'Conf R  S:${_conf(m.rightShoulderConf)} E:${_conf(m.rightElbowConf)} W:${_conf(m.rightWristConf)} H:${_conf(m.rightHipConf)}',
            style: style,
          ),
        ],
      ),
    );
  }
}
