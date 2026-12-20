import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../pose/domain/entities/pose_detection_result.dart';
import '../../domain/entities/push_up_state.dart';
import '../../domain/entities/workout_exercise.dart';
import '../../domain/usecases/angle_smoother.dart';
import '../../domain/usecases/pose_posture_helper.dart';
import '../../domain/usecases/push_up_rep_counter.dart';

part 'push_up_tracker_controller.g.dart';

/// Holds the currently selected live-tracked exercise on the `/pose` screen.
///
/// Kept alive so selecting an exercise from the detail screen persists into
/// the `/pose` route when navigating.
@Riverpod(keepAlive: true)
class SelectedExercise extends _$SelectedExercise {
  @override
  WorkoutExercise build() => WorkoutExercise.squat;

  void select(WorkoutExercise exercise) {
    if (state != exercise) {
      state = exercise;
    }
  }
}

/// Connects live [PoseDetectionResult] frames to [PosePostureHelper],
/// [AngleSmoother], and [PushUpRepCounter] for real-time push-up rep counting.
@riverpod
class PushUpTrackerController extends _$PushUpTrackerController {
  final PushUpRepCounter _counter = PushUpRepCounter(
    confirmationFrames: 4,
    minRepDuration: const Duration(milliseconds: 700),
  );
  final AngleSmoother _smoother = AngleSmoother(alpha: 0.30);

  @override
  PushUpSnapshot build() {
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

    if (!PosePostureHelper.isPushUpPosition(pose)) {
      _smoother.reset();
      state = _counter.update(null, isInPosition: false);
      return;
    }

    final rawAngle = PosePostureHelper.extractElbowAngle(pose);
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
