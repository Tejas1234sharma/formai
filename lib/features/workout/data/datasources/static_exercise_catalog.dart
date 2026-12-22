import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';

/// Built-in MVP exercise library for FormAI (Squat, Push-up, Plank).
///
/// Can later be replaced or backed by the Supabase `exercises` table without
/// changing presentation widgets.
const List<ExerciseInfo> kDefaultExerciseCatalog = [
  ExerciseInfo(
    id: 'squat',
    exercise: WorkoutExercise.squat,
    name: 'Squat',
    tagline: 'Build lower-body strength and mobility',
    description:
        'A foundational compound lower-body exercise that builds leg strength, glute power, and hip mobility while training core stability.',
    targetMuscles: ['Quads', 'Glutes', 'Hamstrings', 'Core'],
    difficulty: ExerciseDifficulty.beginner,
    estimatedCaloriesPerMinute: 8,
    steps: [
      'Stand with feet shoulder-width apart and toes slightly turned out.',
      'Brace your core and keep your chest lifted.',
      'Push your hips back and bend your knees to lower down with control.',
      'Lower until your thighs are parallel or below parallel (knee angle under 100°).',
      'Drive through your mid-foot and heels to return to a full standing position.',
    ],
    commonMistakes: [
      'Stopping too shallow (half squats will not count).',
      'Collapsing the chest forward instead of staying upright.',
      'Rushing the rep or bouncing at the bottom.',
      'Lifting heels off the floor during descent.',
    ],
    formChecks: [
      'Knee depth under 100° at the bottom for a valid rep.',
      'Full return to standing (knee angle 160°+) to complete the rep.',
      'Upright torso check blocks accidental counts while lying down.',
      'Voice coach counts reps aloud and cues "Go deeper" on shallow reps.',
    ],
    trackedJoints: 'Hip · Knee · Ankle (best visible side)',
    thresholdText: 'Bottom knee angle < 100° · Standing ≥ 160°',
    cameraTip:
        'Side view, portrait mode: prop your phone upright about waist-high, 2–3 meters away, so your hip, knee, and ankle stay visible.',
  ),
  ExerciseInfo(
    id: 'push_up',
    exercise: WorkoutExercise.pushUp,
    name: 'Push-up',
    tagline: 'Strengthen chest, shoulders, triceps, and core',
    description:
        'A classic bodyweight pushing movement targeting upper-body strength and trunk rigidity with a guided form-check countdown before counting.',
    targetMuscles: ['Chest', 'Triceps', 'Shoulders', 'Core'],
    difficulty: ExerciseDifficulty.intermediate,
    estimatedCaloriesPerMinute: 7,
    steps: [
      'Start in a high plank with hands roughly under your shoulders and arms straight.',
      'Keep your body in a straight line from shoulders to ankles.',
      'Hold good starting form through the 2-second check and 3-2-1 countdown.',
      'Bend your elbows to lower your chest below a 90° elbow angle.',
      'Press through your palms until your arms return to full extension.',
    ],
    commonMistakes: [
      'Partial reps that never bend the elbows below 90°.',
      'Hands placed too far forward or too far back from the shoulders.',
      'Letting hips sag or piking them up during the movement.',
      'Starting reps before straightening arms and locking in form.',
    ],
    formChecks: [
      'Pre-start checklist: arms straight (> 160°), hands under shoulders, back straight (> 160°), and body horizontal in frame.',
      'Bottom elbow angle under 90° for full depth; top extension ≥ 160°.',
      'Bad back warning ("Keep your back straight") if alignment drops below 145° for over 1 second.',
      'Voice coach guides setup cues, counts down "3, 2, 1, go", and counts reps aloud.',
    ],
    trackedJoints: 'Shoulder · Elbow · Wrist · Hip · Ankle',
    thresholdText: 'Bottom elbow < 90° · Top & back setup > 160°',
    cameraTip:
        'Side view, portrait mode: place your phone on the floor at your side, 2–3 meters away, so your shoulder, elbow, wrist, and hip stay visible.',
  ),
  ExerciseInfo(
    id: 'plank',
    exercise: WorkoutExercise.plank,
    name: 'Plank',
    tagline: 'Train core stability and postural endurance',
    description:
        'An isometric core hold that strengthens the abdominals, lower back, shoulders, and glutes while teaching neutral spinal alignment.',
    targetMuscles: ['Abs', 'Lower Back', 'Shoulders', 'Glutes'],
    difficulty: ExerciseDifficulty.beginner,
    estimatedCaloriesPerMinute: 5,
    steps: [
      'Place forearms on the floor with elbows directly beneath your shoulders.',
      'Extend legs straight back with toes planted hip-width apart.',
      'Engage your glutes and abs to keep your body in one straight line.',
      'Hold steady and breathe evenly without sagging or lifting your hips.',
    ],
    commonMistakes: [
      'Letting the lower back arch and hips drop toward the floor.',
      'Piking the hips up too high to reduce core tension.',
      'Holding your breath or letting shoulders shrug toward ears.',
      'Looking straight ahead instead of keeping the neck neutral.',
    ],
    formChecks: [
      'Shoulder–hip–ankle alignment stays within 10° of straight (180°).',
      'Timer runs only while form is valid and pauses automatically on breaks.',
      'Horizontal posture check blocks timing while standing straight.',
      'Voice coach announces every 10 seconds and cues "Hips too high/low".',
    ],
    trackedJoints: 'Shoulder · Hip · Ankle (best visible side)',
    thresholdText: 'Alignment deviation < 10° from 180°',
    cameraTip:
        'Side view, portrait mode: place your phone on the floor at your side, 2–3 meters away, so your shoulder, hip, and ankle form a clear line.',
  ),
];
