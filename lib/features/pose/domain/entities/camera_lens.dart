/// Camera lens direction used by the pose preview.
enum CameraLens {
  front,
  back;

  /// Returns the opposite lens direction.
  CameraLens get opposite => switch (this) {
    CameraLens.front => CameraLens.back,
    CameraLens.back => CameraLens.front,
  };

  /// Human-readable label for display.
  String get label => switch (this) {
    CameraLens.front => 'Front',
    CameraLens.back => 'Back',
  };
}
