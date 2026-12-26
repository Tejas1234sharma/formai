import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/domain/entities/history_summary.dart';
import 'package:form_ai/features/history/domain/entities/workout_session_record.dart';
import 'package:form_ai/features/profile/domain/usecases/calorie_calculator.dart';
import 'package:form_ai/features/schedule/domain/entities/scheduled_workout.dart';
import 'package:form_ai/features/schedule/domain/usecases/schedule_completion_matcher.dart';
import 'package:form_ai/features/workout/data/datasources/static_exercise_catalog.dart';
import 'package:form_ai/features/workout/domain/entities/exercise_info.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';

void main() {
  group('kDefaultExerciseCatalog integrity', () {
    test('contains exactly 36 exercises with unique ids and names', () {
      expect(kDefaultExerciseCatalog.length, 36);

      final ids = kDefaultExerciseCatalog.map((e) => e.id).toSet();
      final names = kDefaultExerciseCatalog.map((e) => e.name).toSet();
      expect(ids.length, 36);
      expect(names.length, 36);
    });

    test('every exercise has complete required fields and valid defaults', () {
      for (final info in kDefaultExerciseCatalog) {
        expect(info.id.trim(), isNotEmpty, reason: info.name);
        expect(info.name.trim(), isNotEmpty, reason: info.id);
        expect(info.tagline.trim(), isNotEmpty, reason: info.id);
        expect(info.description.trim(), isNotEmpty, reason: info.id);
        expect(info.targetMuscles, isNotEmpty, reason: info.id);
        expect(info.steps.length, inInclusiveRange(4, 6), reason: info.id);
        expect(info.commonMistakes.length, 3, reason: info.id);
        expect(info.formTips, isNotEmpty, reason: info.id);
        expect(info.met, greaterThan(0), reason: info.id);
        expect(info.estimatedCaloriesPerMinute, greaterThan(0), reason: info.id);
        expect(info.defaultSets, greaterThan(0), reason: info.id);
        expect(
          (info.defaultReps ?? 0) > 0 || (info.defaultDurationSeconds ?? 0) > 0,
          isTrue,
          reason: '${info.id} must have reps or duration default',
        );
      }
    });

    test('marks only the 7 camera-tracked exercises as camera tracked', () {
      final cameraExercises = kDefaultExerciseCatalog
          .where((e) => e.isCameraTracked)
          .map((e) => e.id)
          .toSet();
      expect(cameraExercises, {
        'squat',
        'push_up',
        'plank',
        'lunges',
        'jumping_jacks',
        'high_knees',
        'mountain_climbers',
      });
    });

    test('covers all 6 categories and all required exercise names', () {
      final categories = kDefaultExerciseCatalog.map((e) => e.category).toSet();
      expect(categories, ExerciseCategory.values.toSet());

      final names = kDefaultExerciseCatalog.map((e) => e.name).toSet();
      const requiredNames = [
        'Squat',
        'Push-up',
        'Plank',
        'Lunges',
        'Glute Bridge',
        'Wall Sit',
        'Calf Raises',
        'Diamond Push-up',
        'Pike Push-up',
        'Dips (chair)',
        'Crunches',
        'Leg Raises',
        'Russian Twist',
        'Mountain Climbers',
        'Burpees',
        'Jumping Jacks',
        'High Knees',
        'Butt Kicks',
        'Skater Jumps',
        'Bicycle Crunch',
        'Superman',
        'Bird Dog',
        'Dead Bug',
        'Side Plank',
        'Cobra Stretch',
        'Child Pose',
        'Cat-Cow',
        'Downward Dog',
        'Shoulder Taps',
        'Bear Crawl',
        'Inchworm',
        'Squat Hold',
        'Reverse Lunges',
        'Step-ups',
        'Tricep Extensions',
        'Bicep Curls (dumbbell)',
      ];
      for (final expected in requiredNames) {
        expect(names.contains(expected), isTrue, reason: 'Missing $expected');
      }
    });

    test('findExerciseInfoByKey resolves both catalog id and enum name', () {
      expect(findExerciseInfoByKey('push_up')?.name, 'Push-up');
      expect(findExerciseInfoByKey('pushUp')?.name, 'Push-up');
      expect(findExerciseInfoByKey('lunges')?.name, 'Lunges');
      expect(findExerciseInfoByKey('unknown_id'), isNull);
    });
  });

  group('Timer exercise calorie & history compatibility', () {
    test('CalorieCalculator.calculateWithMet uses explicit MET and 70kg fallback', () {
      final defaultWeight = CalorieCalculator.calculateWithMet(
        met: 9.0,
        duration: const Duration(minutes: 10),
      );
      expect(defaultWeight.usedDefaultWeight, isTrue);
      expect(defaultWeight.calories, closeTo(9.0 * 70.0 * (10 / 60), 0.001));

      final customWeight = CalorieCalculator.calculateWithMet(
        met: 4.5,
        weightKg: 60.0,
        duration: const Duration(minutes: 20),
      );
      expect(customWeight.usedDefaultWeight, isFalse);
      expect(customWeight.calories, closeTo(4.5 * 60.0 * (20 / 60), 0.001));
    });

    test('custom timer sessions do not pollute Squat personal bests or schedule ticks', () {
      final today = DateTime(2026, 12, 24, 10, 0);
      final sessions = [
        WorkoutSessionRecord(
          id: 1,
          exercise: WorkoutExercise.squat,
          customExerciseId: 'burpees',
          customExerciseName: 'Burpees',
          startedAt: today,
          endedAt: today.add(const Duration(minutes: 5)),
          reps: 30,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 5),
          caloriesBurned: 50,
          synced: false,
          updatedAt: today,
        ),
      ];

      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: today,
      );
      expect(summary.totalWorkouts, 1);
      expect(summary.totalReps, 30);
      expect(summary.personalBests.maxSquats, 0);

      final squatPlan = ScheduledWorkout(
        weekday: today.weekday,
        type: ScheduledWorkoutType.squat,
        targetValue: 15,
        updatedAt: today,
      );
      expect(
        ScheduleCompletionMatcher.isPlanCompletedOnDate(
          plan: squatPlan,
          sessions: sessions,
          date: today,
        ),
        isFalse,
      );
    });

    test('lunges sessions contribute to personal bests, totals, and streaks', () {
      final today = DateTime(2026, 12, 26, 10, 0);
      final sessions = [
        WorkoutSessionRecord(
          id: 10,
          exercise: WorkoutExercise.lunges,
          startedAt: today,
          endedAt: today.add(const Duration(minutes: 4)),
          reps: 16,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 4),
          caloriesBurned: 21.0,
          synced: false,
          updatedAt: today,
        ),
      ];

      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: today,
      );
      expect(summary.totalWorkouts, 1);
      expect(summary.totalReps, 16);
      expect(summary.personalBests.maxLunges, 16);
      expect(summary.streak.currentStreak, 1);
      expect(summary.weeklyCalories, closeTo(21.0, 0.001));
    });
    test('jumping jacks sessions contribute to personal bests, totals, and streaks', () {
      final today = DateTime(2026, 12, 26, 13, 0);
      final sessions = [
        WorkoutSessionRecord(
          id: 11,
          exercise: WorkoutExercise.jumpingJacks,
          startedAt: today,
          endedAt: today.add(const Duration(minutes: 2)),
          reps: 40,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 2),
          caloriesBurned: 19.0,
          synced: false,
          updatedAt: today,
        ),
      ];

      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: today,
      );
      expect(summary.totalWorkouts, 1);
      expect(summary.totalReps, 40);
      expect(summary.personalBests.maxJumpingJacks, 40);
      expect(summary.streak.currentStreak, 1);
      expect(summary.weeklyCalories, closeTo(19.0, 0.001));
    });
    test('high knees sessions contribute to personal bests, totals, and streaks', () {
      final today = DateTime(2026, 12, 26, 14, 0);
      final sessions = [
        WorkoutSessionRecord(
          id: 12,
          exercise: WorkoutExercise.highKnees,
          startedAt: today,
          endedAt: today.add(const Duration(minutes: 2)),
          reps: 50,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 2),
          caloriesBurned: 20.0,
          synced: false,
          updatedAt: today,
        ),
      ];

      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: today,
      );
      expect(summary.totalWorkouts, 1);
      expect(summary.totalReps, 50);
      expect(summary.personalBests.maxHighKnees, 50);
      expect(summary.streak.currentStreak, 1);
      expect(summary.weeklyCalories, closeTo(20.0, 0.001));
    });
    test('mountain climbers sessions contribute to personal bests, totals, and streaks', () {
      final today = DateTime(2026, 12, 26, 14, 30);
      final sessions = [
        WorkoutSessionRecord(
          id: 13,
          exercise: WorkoutExercise.mountainClimbers,
          startedAt: today,
          endedAt: today.add(const Duration(minutes: 2)),
          reps: 44,
          plankDuration: Duration.zero,
          sessionDuration: const Duration(minutes: 2),
          caloriesBurned: 19.0,
          synced: false,
          updatedAt: today,
        ),
      ];

      final summary = HistorySummary.fromSessions(
        sessions,
        referenceDate: today,
      );
      expect(summary.totalWorkouts, 1);
      expect(summary.totalReps, 44);
      expect(summary.personalBests.maxMountainClimbers, 44);
      expect(summary.streak.currentStreak, 1);
      expect(summary.weeklyCalories, closeTo(19.0, 0.001));
    });
  });
}
