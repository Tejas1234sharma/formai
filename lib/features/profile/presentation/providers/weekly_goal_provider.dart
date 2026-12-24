import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/storage/storage_providers.dart';

part 'weekly_goal_provider.g.dart';

const String kWeeklyWorkoutGoalPrefsKey = 'weekly_workout_goal';
const int kDefaultWeeklyWorkoutGoal = 5;
const int kMinWeeklyWorkoutGoal = 1;
const int kMaxWeeklyWorkoutGoal = 14;

/// Persists the user's weekly workout target (defaults to 5).
@Riverpod(keepAlive: true)
class WeeklyGoalController extends _$WeeklyGoalController {
  @override
  int build() {
    unawaited(_loadSaved());
    return kDefaultWeeklyWorkoutGoal;
  }

  Future<void> _loadSaved() async {
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      final saved = prefs.getInt(kWeeklyWorkoutGoalPrefsKey);
      if (saved != null && ref.mounted) {
        final clamped = saved.clamp(
          kMinWeeklyWorkoutGoal,
          kMaxWeeklyWorkoutGoal,
        );
        if (clamped != state) {
          state = clamped;
        }
      }
    } catch (_) {
      // Keep default weekly goal when preferences cannot be read.
    }
  }

  Future<void> setGoal(int goal) async {
    final clamped = goal.clamp(kMinWeeklyWorkoutGoal, kMaxWeeklyWorkoutGoal);
    state = clamped;
    try {
      final prefs = await ref.read(sharedPreferencesProvider.future);
      await prefs.setInt(kWeeklyWorkoutGoalPrefsKey, clamped);
    } catch (_) {
      // Keep in-memory change even if persistence fails.
    }
  }
}
