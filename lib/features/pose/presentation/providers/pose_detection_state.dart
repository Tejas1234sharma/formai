import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/pose_detection_result.dart';

part 'pose_detection_state.freezed.dart';

/// Live state of on-device pose detection overlaid on the camera preview.
@freezed
abstract class PoseOverlayState with _$PoseOverlayState {
  const factory PoseOverlayState({
    PoseDetectionResult? pose,
    @Default(0.0) double fps,
    @Default(18) int targetFps,
    @Default(false) bool isActive,
  }) = _PoseOverlayState;
}
