import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/squat_state.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/squat_rep_counter.dart';

part 'squat_tracker_controller.g.dart';

/// Connects live [PoseDetectionResult] frames to [AngleSmoother] and
/// [SquatRepCounter] for real-time squat rep counting.
@riverpod
class SquatTrackerController extends _$SquatTrackerController {
  final SquatRepCounter _counter = SquatRepCounter();
  final AngleSmoother _smoother = AngleSmoother(alpha: 0.45);

  @override
  SquatSnapshot build() {
    _counter.reset();
    _smoother.reset();
    return _counter.snapshot;
  }

  /// Processes a new pose detection result (or `null` when tracking pauses or
  /// no person is in frame) without resetting the rep count.
  void updatePose(PoseDetectionResult? pose) {
    final rawAngle = pose == null
        ? null
        : SquatRepCounter.extractKneeAngle(pose);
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
