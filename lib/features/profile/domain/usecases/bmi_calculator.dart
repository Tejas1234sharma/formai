import '../entities/user_profile.dart';

/// Pure Dart BMI calculator and category classifier.
abstract final class BmiCalculator {
  /// Calculates BMI (`weightKg / (heightM^2)`) and maps it to a [BmiCategory].
  ///
  /// Returns `null` when [heightCm] or [weightKg] is not positive or not finite.
  static BmiResult? calculate({
    required double heightCm,
    required double weightKg,
  }) {
    if (!heightCm.isFinite ||
        !weightKg.isFinite ||
        heightCm <= 0 ||
        weightKg <= 0) {
      return null;
    }

    final heightM = heightCm / 100.0;
    final value = weightKg / (heightM * heightM);
    return BmiResult(value: value, category: categorize(value));
  }

  /// Classifies a BMI score using standard WHO thresholds.
  static BmiCategory categorize(double bmi) {
    if (bmi < 18.5) return BmiCategory.underweight;
    if (bmi < 25.0) return BmiCategory.normal;
    if (bmi < 30.0) return BmiCategory.overweight;
    return BmiCategory.obese;
  }
}
