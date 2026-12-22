import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/history/domain/usecases/streak_calculator.dart';

void main() {
  group('StreakCalculator', () {
    test('returns 0 for empty history', () {
      final result = StreakCalculator.calculate(
        const [],
        referenceDate: DateTime(2026, 12, 22, 15, 0),
      );
      expect(result.currentStreak, 0);
      expect(result.bestStreak, 0);
    });

    test('counts consecutive days ending today and deduplicates same day', () {
      final ref = DateTime(2026, 12, 22, 15, 0);
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 22, 7, 0),
        DateTime(2026, 12, 22, 18, 0), // same day
        DateTime(2026, 12, 21, 9, 0),
        DateTime(2026, 12, 20, 8, 30),
      ], referenceDate: ref);

      expect(result.currentStreak, 3);
      expect(result.bestStreak, 3);
    });

    test('preserves yesterday streak when today is not done yet', () {
      final ref = DateTime(2026, 12, 22, 10, 0);
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 21, 19, 0),
        DateTime(2026, 12, 20, 19, 0),
        DateTime(2026, 12, 19, 19, 0),
      ], referenceDate: ref);

      expect(result.currentStreak, 3);
      expect(result.bestStreak, 3);
    });

    test('breaks current streak on gap day while keeping best streak ever', () {
      final ref = DateTime(2026, 12, 22, 12, 0);
      final result = StreakCalculator.calculate([
        // Current streak: 1 day (Dec 22)
        DateTime(2026, 12, 22, 8, 0),
        // Gap on Dec 21
        // Older 4-day best streak: Dec 10–13
        DateTime(2026, 12, 10, 8, 0),
        DateTime(2026, 12, 11, 8, 0),
        DateTime(2026, 12, 12, 8, 0),
        DateTime(2026, 12, 13, 8, 0),
      ], referenceDate: ref);

      expect(result.currentStreak, 1);
      expect(result.bestStreak, 4);
    });

    test('returns currentStreak 0 when last workout was 2+ days ago', () {
      final ref = DateTime(2026, 12, 22, 12, 0);
      final result = StreakCalculator.calculate([
        DateTime(2026, 12, 20, 8, 0),
        DateTime(2026, 12, 19, 8, 0),
      ], referenceDate: ref);

      expect(result.currentStreak, 0);
      expect(result.bestStreak, 2);
    });

    test('handles month and year boundaries cleanly', () {
      // Crossing Dec 31 -> Jan 1
      final jan2 = DateTime(2027, 1, 2, 10, 0);
      final yearResult = StreakCalculator.calculate([
        DateTime(2026, 12, 30, 8, 0),
        DateTime(2026, 12, 31, 8, 0),
        DateTime(2027, 1, 1, 8, 0),
        DateTime(2027, 1, 2, 8, 0),
      ], referenceDate: jan2);
      expect(yearResult.currentStreak, 4);
      expect(yearResult.bestStreak, 4);

      // Crossing Jan 31 -> Feb 1 (non-leap year Feb 28 -> Mar 1)
      final mar1 = DateTime(2026, 3, 1, 10, 0);
      final monthResult = StreakCalculator.calculate([
        DateTime(2026, 2, 27, 8, 0),
        DateTime(2026, 2, 28, 8, 0),
        DateTime(2026, 3, 1, 8, 0),
      ], referenceDate: mar1);
      expect(monthResult.currentStreak, 3);
      expect(monthResult.bestStreak, 3);
    });
  });
}
