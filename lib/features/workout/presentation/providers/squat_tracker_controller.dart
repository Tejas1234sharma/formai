import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/squat_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/pose_posture_helper.dart';
import '../../domain/usecases/squat_rep_counter.dart';

part 'squat_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [SquatRepCounter] for real-time squat rep counting.
@riverpod
class SquatTrackerController extends _$SquatTrackerController {
  final SquatRepCounter _counter = SquatRepCounter(
    confirmationFrames: 4,
    minRepDuration: const Duration(milliseconds: 700),
  );
  final AngleSmoother _smoother = AngleSmoother(alpha: 0.30);

  @override
  SquatSnapshot build() {
    _counter.reset();
    _smoother.reset();
    return _counter.snapshot;
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    if (pose == null || pose.landmarks.isEmpty) {
      state = _counter.update(null);
      return;
    }

    if (!PosePostureHelper.isSquatPosition(pose)) {
      _smoother.reset();
      state = _counter.update(null, isInPosition: false);
      return;
    }

    final rawAngle = PosePostureHelper.extractKneeAngle(pose);
    final smoothedAngle = _smoother.add(rawAngle);
    state = _counter.update(smoothedAngle);
  }

  /// Resets the rep counter, state machine, and smoothing filter.
  void reset() {
    _smoother.reset();
    _counter.reset();
    state = _counter.snapshot;
  }
}
