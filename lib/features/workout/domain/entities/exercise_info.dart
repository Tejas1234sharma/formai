import 'workout_exercise.dart';

/// Top-level workout category used for browsing and filtering in the library.
enum ExerciseCategory {
  chest,
  legs,
  core,
  arms,
  cardio,
  stretching;

  /// Human-readable chip/label name.
  String get label => switch (this) {
    ExerciseCategory.chest => 'Chest',
    ExerciseCategory.legs => 'Legs',
    ExerciseCategory.core => 'Core',
    ExerciseCategory.arms => 'Arms',
    ExerciseCategory.cardio => 'Cardio',
    ExerciseCategory.stretching => 'Stretching',
  };
}

/// Equipment required to perform an exercise.
enum ExerciseEquipment {
  none,
  dumbbell,
  chair,
  wall,
  mat,
  bench;

  /// Human-readable label shown on detail views.
  String get label => switch (this) {
    ExerciseEquipment.none => 'None',
    ExerciseEquipment.dumbbell => 'Dumbbell',
    ExerciseEquipment.chair => 'Chair',
    ExerciseEquipment.wall => 'Wall',
    ExerciseEquipment.mat => 'Mat',
    ExerciseEquipment.bench => 'Bench',
  };
}

/// Relative difficulty level for an exercise.
enum ExerciseDifficulty {
  beginner,
  intermediate,
  advanced;

  /// Human-readable label shown in cards and detail views.
  String get label => switch (this) {
    ExerciseDifficulty.beginner => 'Beginner',
    ExerciseDifficulty.intermediate => 'Intermediate',
    ExerciseDifficulty.advanced => 'Advanced',
  };
}

/// Pure-Dart metadata describing an exercise in the Kinetiq library.
///
/// Supports both live camera-tracked exercises (`exercise != null`) and guided
/// timer exercises (`exercise == null`).
class ExerciseInfo {
  const ExerciseInfo({
    required this.id,
    required this.name,
    required this.category,
    required this.tagline,
    required this.description,
    required this.targetMuscles,
    required this.difficulty,
    required this.equipment,
    required this.met,
    required this.estimatedCaloriesPerMinute,
    required this.defaultSets,
    required this.defaultRestSeconds,
    required this.steps,
    required this.commonMistakes,
    required this.formTips,
    this.exercise,
    this.defaultReps,
    this.defaultDurationSeconds,
    this.formChecks = const [],
    this.trackedJoints = '',
    this.thresholdText = '',
    this.cameraTip = '',
    this.videoUrl,
    this.videoThumbnailUrl,
  });

  final String id;

  /// Non-null only for live camera-tracked exercises (Squat, Push-up, Plank).
  final WorkoutExercise? exercise;

  final String name;
  final ExerciseCategory category;
  final String tagline;
  final String description;
  final List<String> targetMuscles;
  final ExerciseDifficulty difficulty;
  final ExerciseEquipment equipment;

  /// Metabolic equivalent of task (MET) used by `CalorieCalculator`.
  final double met;

  /// Rounded kcal/min preview assuming a 70 kg athlete.
  final int estimatedCaloriesPerMinute;

  final int defaultSets;
  final int? defaultReps;
  final int? defaultDurationSeconds;
  final int defaultRestSeconds;

  final List<String> steps;
  final List<String> commonMistakes;
  final List<String> formTips;

  /// Camera-specific form checks (empty for non-camera exercises).
  final List<String> formChecks;
  final String trackedJoints;
  final String thresholdText;
  final String cameraTip;

  /// Optional demo guide video URL (HTTPS MP4/HLS). `null`/empty means no video yet.
  final String? videoUrl;

  /// Optional preview thumbnail URL shown before the user taps play.
  final String? videoThumbnailUrl;

  bool get isCameraTracked => exercise != null;
  bool get isTimedExercise => defaultDurationSeconds != null;

  /// Trimmed non-empty video URL, or `null` when unavailable.
  String? get effectiveVideoUrl {
    final trimmed = videoUrl?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Trimmed non-empty thumbnail URL, or `null` when unavailable.
  String? get effectiveVideoThumbnailUrl {
    final trimmed = videoThumbnailUrl?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// True when a non-empty guide video URL is configured for this exercise.
  bool get hasVideo => effectiveVideoUrl != null;

  /// Returns a copy with updated optional media fields.
  ExerciseInfo copyWith({
    String? videoUrl,
    String? videoThumbnailUrl,
  }) {
    return ExerciseInfo(
      id: id,
      exercise: exercise,
      name: name,
      category: category,
      tagline: tagline,
      description: description,
      targetMuscles: targetMuscles,
      difficulty: difficulty,
      equipment: equipment,
      met: met,
      estimatedCaloriesPerMinute: estimatedCaloriesPerMinute,
      defaultSets: defaultSets,
      defaultReps: defaultReps,
      defaultDurationSeconds: defaultDurationSeconds,
      defaultRestSeconds: defaultRestSeconds,
      steps: steps,
      commonMistakes: commonMistakes,
      formTips: formTips,
      formChecks: formChecks,
      trackedJoints: trackedJoints,
      thresholdText: thresholdText,
      cameraTip: cameraTip,
      videoUrl: videoUrl ?? this.videoUrl,
      videoThumbnailUrl: videoThumbnailUrl ?? this.videoThumbnailUrl,
    );
  }

  /// Short prescription string such as `"3 × 12 reps"` or `"3 × 45s"`.
  String get defaultPrescription {
    if (defaultDurationSeconds != null) {
      return '$defaultSets × ${defaultDurationSeconds}s';
    }
    return '$defaultSets × ${defaultReps ?? 10} reps';
  }
}
