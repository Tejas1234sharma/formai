/// Computed consecutive workout day streaks.
class StreakSummary {
  const StreakSummary({
    required this.currentStreak,
    required this.bestStreak,
  });

  /// Consecutive days ending at today (or yesterday if today is still pending).
  final int currentStreak;

  /// Longest consecutive day run ever recorded.
  final int bestStreak;
}

/// Pure Dart streak calculator operating on local calendar dates only.
abstract final class StreakCalculator {
  /// Calculates [StreakSummary] from workout completion timestamps.
  ///
  /// - Multiple workouts on the same calendar day count as one active day.
  /// - If today has no workout yet, yesterday's streak is preserved so the
  ///   streak does not break until a full day is missed.
  /// - Calendar arithmetic uses `DateTime(y, m, d ± 1)` so month, year, and
  ///   DST boundaries are handled safely.
  static StreakSummary calculate(
    Iterable<DateTime> completedDates, {
    DateTime? referenceDate,
  }) {
    final activeDays = <DateTime>{};
    for (final raw in completedDates) {
      final local = raw.toLocal();
      activeDays.add(DateTime(local.year, local.month, local.day));
    }

    if (activeDays.isEmpty) {
      return const StreakSummary(currentStreak: 0, bestStreak: 0);
    }

    final now = (referenceDate ?? DateTime.now()).toLocal();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    // Current streak starts at today if completed, otherwise yesterday.
    var currentStreak = 0;
    DateTime? cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(yesterday)) {
      cursor = yesterday;
    }

    while (cursor != null && activeDays.contains(cursor)) {
      currentStreak++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    // Best streak ever across all unique sorted days.
    final sortedDays = activeDays.toList()..sort();
    var bestStreak = 1;
    var runLength = 1;
    for (var i = 1; i < sortedDays.length; i++) {
      final prev = sortedDays[i - 1];
      final expectedNext = DateTime(prev.year, prev.month, prev.day + 1);
      if (sortedDays[i] == expectedNext) {
        runLength++;
        if (runLength > bestStreak) {
          bestStreak = runLength;
        }
      } else {
        runLength = 1;
      }
    }

    return StreakSummary(
      currentStreak: currentStreak,
      bestStreak: bestStreak,
    );
  }
}
