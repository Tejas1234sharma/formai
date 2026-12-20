/// Supported live-tracked exercises on the `/pose` screen.
enum WorkoutExercise {
  squat,
  pushUp;

  /// Human-readable exercise name.
  String get label => switch (this) {
    WorkoutExercise.squat => 'Squat',
    WorkoutExercise.pushUp => 'Push-up',
  };
}
