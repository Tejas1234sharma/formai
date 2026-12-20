import 'package:material_ui/material_ui.dart';

import '../../domain/entities/pose_detection_result.dart';
import '../../domain/entities/pose_joint.dart';
import '../utils/pose_coordinate_transformer.dart';

/// Paints detected pose landmarks and anatomical bone connections over the
/// camera preview.
class PoseSkeletonPainter extends CustomPainter {
  const PoseSkeletonPainter({
    required this.pose,
    this.minConfidence = 0.5,
  });

  final PoseDetectionResult? pose;
  final double minConfidence;

  static const Color _boneColor = Color(0xFF00E5C4);
  static const Color _jointFillColor = Color(0xFF00E5C4);
  static const Color _jointStrokeColor = Colors.white;

  static const Set<PoseJoint> _majorJoints = {
    PoseJoint.nose,
    PoseJoint.leftShoulder,
    PoseJoint.rightShoulder,
    PoseJoint.leftElbow,
    PoseJoint.rightElbow,
    PoseJoint.leftWrist,
    PoseJoint.rightWrist,
    PoseJoint.leftHip,
    PoseJoint.rightHip,
    PoseJoint.leftKnee,
    PoseJoint.rightKnee,
    PoseJoint.leftAnkle,
    PoseJoint.rightAnkle,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final result = pose;
    if (result == null || result.landmarks.isEmpty) return;

    final bonePaint = Paint()
      ..color = _boneColor.withValues(alpha: 0.9)
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final jointFillPaint = Paint()
      ..color = _jointFillColor
      ..style = PaintingStyle.fill;

    final jointStrokePaint = Paint()
      ..color = _jointStrokeColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke;

    final mappedPoints = <PoseJoint, Offset>{};
    for (final entry in result.landmarks.entries) {
      final point = entry.value;
      if (point.likelihood < minConfidence) continue;

      final mapped = PoseCoordinateTransformer.mapToViewport(
        x: point.x,
        y: point.y,
        imageWidth: result.imageWidth,
        imageHeight: result.imageHeight,
        rotationDegrees: result.rotationDegrees,
        swapDimensionsForRotation: result.swapDimensionsForRotation,
        isMirrored: result.isMirrored,
        viewportWidth: size.width,
        viewportHeight: size.height,
      );
      mappedPoints[entry.key] = Offset(mapped.dx, mapped.dy);
    }

    for (final (startJoint, endJoint) in poseSkeletonConnections) {
      final start = mappedPoints[startJoint];
      final end = mappedPoints[endJoint];
      if (start == null || end == null) continue;
      canvas.drawLine(start, end, bonePaint);
    }

    for (final entry in mappedPoints.entries) {
      final radius = _majorJoints.contains(entry.key) ? 6.0 : 3.5;
      canvas.drawCircle(entry.value, radius, jointFillPaint);
      canvas.drawCircle(entry.value, radius, jointStrokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant PoseSkeletonPainter oldDelegate) {
    return !identical(oldDelegate.pose, pose) ||
        oldDelegate.minConfidence != minConfidence;
  }
}
