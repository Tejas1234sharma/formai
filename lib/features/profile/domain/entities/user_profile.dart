import '../usecases/bmi_calculator.dart';

/// User's primary fitness goal.
enum FitnessGoal {
  loseFat('Lose fat'),
  buildMuscle('Build muscle'),
  stayFit('Stay fit');

  const FitnessGoal(this.label);

  final String label;
}

/// Standard BMI category classification.
enum BmiCategory {
  underweight('Underweight'),
  normal('Normal'),
  overweight('Overweight'),
  obese('Obese');

  const BmiCategory(this.label);

  final String label;
}

/// Computed Body Mass Index and its category.
class BmiResult {
  const BmiResult({required this.value, required this.category});

  final double value;
  final BmiCategory category;

  String get formattedValue => value.toStringAsFixed(1);
}

/// Platform-neutral offline user profile.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.goal,
    required this.updatedAt,
  });

  final String name;
  final int age;
  final double heightCm;
  final double weightKg;
  final FitnessGoal goal;
  final DateTime updatedAt;

  /// Computed BMI from [heightCm] and [weightKg], or `null` if invalid.
  BmiResult? get bmi => BmiCalculator.calculate(
    heightCm: heightCm,
    weightKg: weightKg,
  );
}
