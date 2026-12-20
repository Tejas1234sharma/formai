import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/plank_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/plank_tracker.dart';
import '../../domain/usecases/pose_posture_helper.dart';

part 'plank_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PlankTracker] for real-time plank form timing.
@riverpod
class PlankTrackerController extends _$PlankTrackerController {
  final PlankTracker _tracker = PlankTracker(confirmationFrames: 3);
  final AngleSmoother _smoother = AngleSmoother(alpha: 0.30);

  @override
  PlankSnapshot build() {
    _tracker.reset();
    _smoother.reset();
    return _tracker.snapshot;
  }

  /// Processes a new pose detection result (or `null` when paused or out of
  /// frame) without resetting elapsed plank hold time.
  void updatePose(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      state = _tracker.update(alignmentAngle: null);
      return;
    }

    if (!PosePostureHelper.isPlankPosition(pose)) {
      _smoother.reset();
      state = _tracker.update(alignmentAngle: null, isInPosition: false);
      return;
    }

    final alignment = PosePostureHelper.extractPlankAlignment(pose);
    if (alignment == null) {
      state = _tracker.update(alignmentAngle: null);
      return;
    }

    final smoothedAngle = _smoother.add(alignment.angleDegrees);
    state = _tracker.update(
      alignmentAngle: smoothedAngle,
      direction: alignment.direction,
    );
  }

  /// Resets elapsed hold time, timer status, feedback, and smoothing filter.
  void reset() {
    _smoother.reset();
    _tracker.reset();
    state = _tracker.snapshot;
  }
}
