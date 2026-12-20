import 'pose_joint.dart';

/// A single detected body landmark in image pixel coordinates.
class PoseLandmarkPoint {
  const PoseLandmarkPoint({
    required this.joint,
    required this.x,
    required this.y,
    required this.z,
    required this.likelihood,
  });

  final PoseJoint joint;
  final double x;
  final double y;
  final double z;

  /// Confidence score in the range [0.0, 1.0].
  final double likelihood;
}
