import '../../domain/entities/exercise_info.dart';
import '../../domain/entities/workout_exercise.dart';

/// Built-in MVP exercise library for FormAI (Squat, Push-up, Plank).
///
/// Can later be replaced or backed by the Supabase `exercises` table without
/// changing presentation widgets.
const List<ExerciseInfo> kDefaultExerciseCatalog = [
  ExerciseInfo(
    exercise: WorkoutExercise.squat,
    name: 'Squat',
    tagline: 'Build lower-body strength and mobility',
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
    cameraTip:
        'Prop your phone side-on or at a 3/4 angle so your hip, knee, and ankle stay fully visible.',
  ),
  ExerciseInfo(
    exercise: WorkoutExercise.pushUp,
    name: 'Push-up',
    tagline: 'Strengthen chest, shoulders, triceps, and core',
    targetMuscles: ['Chest', 'Triceps', 'Shoulders', 'Core'],
    difficulty: ExerciseDifficulty.intermediate,
    estimatedCaloriesPerMinute: 7,
    steps: [
      'Start in a high plank with hands slightly wider than shoulder-width.',
      'Keep your body in a straight line from head to heels.',
      'Bend your elbows to lower your chest toward the floor with control.',
      'Reach below a 90° elbow angle at the bottom of the rep.',
      'Press through your palms until your arms return to full extension.',
    ],
    commonMistakes: [
      'Partial reps that never bend the elbows below 90°.',
      'Letting hips sag or piking them up during the movement.',
      'Flaring elbows completely straight out to the sides.',
      'Dropping your head instead of keeping a neutral neck.',
    ],
    formChecks: [
      'Elbow angle under 90° at the bottom for full depth.',
      'Full arm extension (elbow angle 160°+) to finish the rep.',
      'Horizontal body check prevents fake counts while standing.',
      'Voice coach counts reps aloud and cues "Go lower" on shallow reps.',
    ],
    cameraTip:
        'FormAI rotates to horizontal view automatically. Place your phone on the floor to your side so your shoulder, elbow, wrist, and hip fit in frame.',
  ),
  ExerciseInfo(
    exercise: WorkoutExercise.plank,
    name: 'Plank',
    tagline: 'Train core stability and postural endurance',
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
    cameraTip:
        'FormAI rotates to horizontal view automatically. Set your phone side-on so your shoulder, hip, and ankle form a clear straight line on screen.',
  ),
];
