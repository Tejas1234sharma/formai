import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../data/datasources/app_database.dart';
import '../../data/repositories/drift_workout_history_repository.dart';
import '../../domain/entities/history_summary.dart';
import '../../domain/entities/workout_session_record.dart';
import '../../domain/repositories/workout_history_repository.dart';
import '../../domain/usecases/streak_calculator.dart';

part 'history_providers.g.dart';

/// App-wide Drift SQLite database instance.
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  final db = AppDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
}

/// Repository abstraction consumed by the UI and `/pose` save flow.
@Riverpod(keepAlive: true)
WorkoutHistoryRepository workoutHistoryRepository(Ref ref) {
  return DriftWorkoutHistoryRepository(ref.watch(appDatabaseProvider));
}

/// Live stream of all locally stored workout sessions, newest first.
@riverpod
Stream<List<WorkoutSessionRecord>> workoutSessions(Ref ref) {
  return ref.watch(workoutHistoryRepositoryProvider).watchSessions();
}

/// Aggregated statistics and day-grouped history derived from [workoutSessions].
@riverpod
AsyncValue<HistorySummary> historySummary(Ref ref) {
  return ref
      .watch(workoutSessionsProvider)
      .whenData(HistorySummary.fromSessions);
}

/// Current and best workout streaks derived from [historySummaryProvider].
@riverpod
StreakSummary streakSummary(Ref ref) {
  return ref.watch(historySummaryProvider).value?.streak ??
      const StreakSummary(currentStreak: 0, bestStreak: 0);
}
