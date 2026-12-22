import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/profile/domain/entities/user_profile.dart';
import 'package:form_ai/features/profile/domain/usecases/bmi_calculator.dart';
import 'package:form_ai/features/profile/domain/usecases/profile_validator.dart';

void main() {
  group('BmiCalculator', () {
    test('calculates BMI and classifies all categories accurately', () {
      // Underweight: 50 kg / 1.75^2 = 16.33
      final underweight = BmiCalculator.calculate(heightCm: 175, weightKg: 50);
      expect(underweight!.value, closeTo(16.33, 0.01));
      expect(underweight.category, BmiCategory.underweight);

      // Normal: 68 kg / 1.75^2 = 22.20
      final normal = BmiCalculator.calculate(heightCm: 175, weightKg: 68);
      expect(normal!.value, closeTo(22.20, 0.01));
      expect(normal.category, BmiCategory.normal);

      // Overweight: 82 kg / 1.75^2 = 26.78
      final overweight = BmiCalculator.calculate(heightCm: 175, weightKg: 82);
      expect(overweight!.value, closeTo(26.78, 0.01));
      expect(overweight.category, BmiCategory.overweight);

      // Obese: 100 kg / 1.75^2 = 32.65
      final obese = BmiCalculator.calculate(heightCm: 175, weightKg: 100);
      expect(obese!.value, closeTo(32.65, 0.01));
      expect(obese.category, BmiCategory.obese);
    });

    test('handles exact category boundary thresholds', () {
      expect(BmiCalculator.categorize(18.49), BmiCategory.underweight);
      expect(BmiCalculator.categorize(18.5), BmiCategory.normal);
      expect(BmiCalculator.categorize(24.99), BmiCategory.normal);
      expect(BmiCalculator.categorize(25.0), BmiCategory.overweight);
      expect(BmiCalculator.categorize(29.99), BmiCategory.overweight);
      expect(BmiCalculator.categorize(30.0), BmiCategory.obese);
    });

    test('returns null for non-positive or non-finite values', () {
      expect(BmiCalculator.calculate(heightCm: 0, weightKg: 70), isNull);
      expect(BmiCalculator.calculate(heightCm: 170, weightKg: -5), isNull);
      expect(
        BmiCalculator.calculate(heightCm: double.nan, weightKg: 70),
        isNull,
      );
      expect(
        BmiCalculator.calculate(heightCm: 170, weightKg: double.infinity),
        isNull,
      );
    });
  });

  group('ProfileValidator', () {
    test('validates name', () {
      expect(ProfileValidator.validateName(''), isNotNull);
      expect(ProfileValidator.validateName('   '), isNotNull);
      expect(ProfileValidator.validateName('Aarav'), isNull);
    });

    test('validates age within 10 to 100 inclusive', () {
      expect(ProfileValidator.validateAge(''), isNotNull);
      expect(ProfileValidator.validateAge('25.5'), isNotNull);
      expect(ProfileValidator.validateAge('9'), isNotNull);
      expect(ProfileValidator.validateAge('101'), isNotNull);
      expect(ProfileValidator.validateAge('10'), isNull);
      expect(ProfileValidator.validateAge('100'), isNull);
      expect(ProfileValidator.validateAge('24'), isNull);
    });

    test('validates height within 100 to 250 cm inclusive', () {
      expect(ProfileValidator.validateHeightCm(''), isNotNull);
      expect(ProfileValidator.validateHeightCm('abc'), isNotNull);
      expect(ProfileValidator.validateHeightCm('99.9'), isNotNull);
      expect(ProfileValidator.validateHeightCm('250.1'), isNotNull);
      expect(ProfileValidator.validateHeightCm('100'), isNull);
      expect(ProfileValidator.validateHeightCm('250'), isNull);
      expect(ProfileValidator.validateHeightCm('172.5'), isNull);
    });

    test('validates weight within 30 to 300 kg inclusive', () {
      expect(ProfileValidator.validateWeightKg(''), isNotNull);
      expect(ProfileValidator.validateWeightKg('xyz'), isNotNull);
      expect(ProfileValidator.validateWeightKg('29.9'), isNotNull);
      expect(ProfileValidator.validateWeightKg('300.1'), isNotNull);
      expect(ProfileValidator.validateWeightKg('30'), isNull);
      expect(ProfileValidator.validateWeightKg('300'), isNull);
      expect(ProfileValidator.validateWeightKg('68.4'), isNull);
    });
  });
}
