/// Supported live-tracked exercises on the `/pose` screen.
enum WorkoutExercise {
  squat,
  pushUp,
  plank,
  lunges,
  jumpingJacks,
  highKnees,
  mountainClimbers;

  /// Human-readable exercise name.
  String get label => switch (this) {
    WorkoutExercise.squat => 'Squat',
    WorkoutExercise.pushUp => 'Push-up',
    WorkoutExercise.plank => 'Plank',
    WorkoutExercise.lunges => 'Lunges',
    WorkoutExercise.jumpingJacks => 'Jumping Jacks',
    WorkoutExercise.highKnees => 'High Knees',
    WorkoutExercise.mountainClimbers => 'Mountain Climbers',
  };
}
