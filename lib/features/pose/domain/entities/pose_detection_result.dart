import 'pose_joint.dart';
import 'pose_landmark_point.dart';

/// Platform-neutral output of a single pose detection pass.
class PoseDetectionResult {
  const PoseDetectionResult({
    required this.landmarks,
    required this.imageWidth,
    required this.imageHeight,
    required this.rotationDegrees,
    required this.isMirrored,
    required this.swapDimensionsForRotation,
  });

  final Map<PoseJoint, PoseLandmarkPoint> landmarks;

  /// Raw frame width reported by the camera stream.
  final double imageWidth;

  /// Raw frame height reported by the camera stream.
  final double imageHeight;

  /// Compensated image rotation angle in degrees (0, 90, 180, or 270).
  final int rotationDegrees;

  /// Whether horizontal mirroring should be applied (true for front camera).
  final bool isMirrored;

  /// True on Android where 90°/270° rotation swaps width and height.
  final bool swapDimensionsForRotation;

  /// Number of landmarks meeting [minConfidence].
  int visibleCount({double minConfidence = 0.5}) {
    var count = 0;
    for (final point in landmarks.values) {
      if (point.likelihood >= minConfidence) {
        count++;
      }
    }
    return count;
  }
}
