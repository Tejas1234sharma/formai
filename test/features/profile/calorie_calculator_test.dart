import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/profile/domain/usecases/calorie_calculator.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';

void main() {
  group('CalorieCalculator', () {
    test('uses exact MET formula for squat, push-up, and plank', () {
      // 1 hour at 80 kg => calories = MET * 80 * 1.0
      final squat = CalorieCalculator.calculate(
        exercise: WorkoutExercise.squat,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(squat.met, 5.0);
      expect(squat.calories, closeTo(400.0, 0.0001));
      expect(squat.usedDefaultWeight, isFalse);

      final pushUp = CalorieCalculator.calculate(
        exercise: WorkoutExercise.pushUp,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(pushUp.met, 3.8);
      expect(pushUp.calories, closeTo(304.0, 0.0001));
      expect(pushUp.usedDefaultWeight, isFalse);

      final plank = CalorieCalculator.calculate(
        exercise: WorkoutExercise.plank,
        weightKg: 80,
        plankDuration: const Duration(hours: 1),
      );
      expect(plank.met, 3.3);
      expect(plank.calories, closeTo(264.0, 0.0001));
      expect(plank.usedDefaultWeight, isFalse);

      final lunges = CalorieCalculator.calculate(
        exercise: WorkoutExercise.lunges,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(lunges.met, 4.5);
      expect(lunges.calories, closeTo(360.0, 0.0001));
      expect(lunges.usedDefaultWeight, isFalse);

      final jacks = CalorieCalculator.calculate(
        exercise: WorkoutExercise.jumpingJacks,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(jacks.met, 8.0);
      expect(jacks.calories, closeTo(640.0, 0.0001));
      expect(jacks.usedDefaultWeight, isFalse);

      final knees = CalorieCalculator.calculate(
        exercise: WorkoutExercise.highKnees,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(knees.met, 8.5);
      expect(knees.calories, closeTo(680.0, 0.0001));
      expect(knees.usedDefaultWeight, isFalse);

      final climbers = CalorieCalculator.calculate(
        exercise: WorkoutExercise.mountainClimbers,
        weightKg: 80,
        sessionDuration: const Duration(hours: 1),
      );
      expect(climbers.met, 8.0);
      expect(climbers.calories, closeTo(640.0, 0.0001));
      expect(climbers.usedDefaultWeight, isFalse);
    });

    test('falls back to 70 kg default weight and marks estimated', () {
      final result = CalorieCalculator.calculate(
        exercise: WorkoutExercise.squat,
        weightKg: null,
        sessionDuration: const Duration(minutes: 30),
      );
      // 5.0 * 70 * 0.5 = 175.0
      expect(result.weightKg, 70.0);
      expect(result.calories, closeTo(175.0, 0.0001));
      expect(result.usedDefaultWeight, isTrue);

      final zeroWeight = CalorieCalculator.calculate(
        exercise: WorkoutExercise.pushUp,
        weightKg: 0,
        sessionDuration: const Duration(minutes: 30),
      );
      expect(zeroWeight.weightKg, 70.0);
      expect(zeroWeight.usedDefaultWeight, isTrue);
    });

    test('estimates duration from reps (3s/rep) when session duration unavailable', () {
      // 20 squats => 60 seconds = 1/60 hour.
      // 5.0 * 72 * (1/60) = 6.0 kcal
      final fromNull = CalorieCalculator.calculate(
        exercise: WorkoutExercise.squat,
        weightKg: 72,
        sessionDuration: null,
        reps: 20,
      );
      expect(fromNull.durationHours, closeTo(1 / 60, 0.00001));
      expect(fromNull.calories, closeTo(6.0, 0.0001));

      final fromZero = CalorieCalculator.calculate(
        exercise: WorkoutExercise.pushUp,
        weightKg: 60,
        sessionDuration: Duration.zero,
        reps: 20,
      );
      // 3.8 * 60 * (1/60) = 3.8 kcal
      expect(fromZero.calories, closeTo(3.8, 0.0001));
    });

    test('prefers plankDuration over sessionDuration for plank', () {
      final result = CalorieCalculator.calculate(
        exercise: WorkoutExercise.plank,
        weightKg: 60,
        plankDuration: const Duration(minutes: 2),
        sessionDuration: const Duration(minutes: 10),
      );
      // 3.3 * 60 * (2/60) = 6.6 kcal
      expect(result.calories, closeTo(6.6, 0.0001));
    });

    test('formats null as dash and marks estimated values with tilde', () {
      expect(CalorieCalculator.format(null), '-');
      expect(CalorieCalculator.format(24.3), '24 kcal');
      expect(CalorieCalculator.format(24.3, estimated: true), '~24 kcal');
      expect(CalorieCalculator.format(3.45), '3.5 kcal');
      expect(CalorieCalculator.format(3.45, estimated: true), '~3.5 kcal');
      expect(CalorieCalculator.format(0), '0 kcal');
    });
  });
}
