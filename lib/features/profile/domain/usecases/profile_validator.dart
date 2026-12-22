/// Pure Dart validation helpers for the user profile form.
abstract final class ProfileValidator {
  static const int minAge = 10;
  static const int maxAge = 100;

  static const double minHeightCm = 100;
  static const double maxHeightCm = 250;

  static const double minWeightKg = 30;
  static const double maxWeightKg = 300;

  /// Validates the user's name (required, non-empty after trimming).
  static String? validateName(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your name.';
    }
    return null;
  }

  /// Validates age as a whole number within `[10, 100]`.
  static String? validateAge(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your age.';
    }
    final age = int.tryParse(trimmed);
    if (age == null) {
      return 'Enter a whole number for age.';
    }
    if (age < minAge || age > maxAge) {
      return 'Age must be between $minAge and $maxAge years.';
    }
    return null;
  }

  /// Validates height in centimeters within `[100, 250]`.
  static String? validateHeightCm(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your height in cm.';
    }
    final height = double.tryParse(trimmed);
    if (height == null || !height.isFinite) {
      return 'Enter a valid number for height.';
    }
    if (height < minHeightCm || height > maxHeightCm) {
      return 'Height must be between ${minHeightCm.toInt()} and ${maxHeightCm.toInt()} cm.';
    }
    return null;
  }

  /// Validates weight in kilograms within `[30, 300]`.
  static String? validateWeightKg(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Please enter your weight in kg.';
    }
    final weight = double.tryParse(trimmed);
    if (weight == null || !weight.isFinite) {
      return 'Enter a valid number for weight.';
    }
    if (weight < minWeightKg || weight > maxWeightKg) {
      return 'Weight must be between ${minWeightKg.toInt()} and ${maxWeightKg.toInt()} kg.';
    }
    return null;
  }
}
