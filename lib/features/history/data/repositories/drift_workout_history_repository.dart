import 'dart:math';

import 'package:drift/drift.dart';

import '../../../workout/data/datasources/static_exercise_catalog.dart';
import '../../../workout/domain/entities/workout_exercise.dart';
import '../../domain/entities/workout_session_record.dart';
import '../../domain/repositories/workout_history_repository.dart';
import '../datasources/app_database.dart';

/// Local Drift-backed implementation of [WorkoutHistoryRepository].
///
/// Designed so a future syncing repository can wrap this class and push
/// unsynced rows (`synced == false`) to Supabase without changing the UI.
class DriftWorkoutHistoryRepository implements WorkoutHistoryRepository {
  DriftWorkoutHistoryRepository(this._database);

  final AppDatabase _database;

  static final Random _random = Random();

  static String generateClientId() {
    final ts = DateTime.now().toUtc().microsecondsSinceEpoch.toRadixString(36);
    final salt = _random.nextInt(1 << 30).toRadixString(36);
    return '$ts-$salt';
  }

  static String _humanizeSlug(String slug) {
    final words = slug.split(RegExp(r'[_-]+')).where((w) => w.isNotEmpty);
    if (words.isEmpty) return 'Workout';
    return words
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  @override
  Future<int> saveSession(NewWorkoutSession session) {
    final now = DateTime.now();
    return _database
        .into(_database.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            exerciseType: session.storedExerciseType,
            startedAt: session.startedAt,
            endedAt: session.endedAt,
            reps: Value(session.reps),
            plankDurationSec: Value(session.plankDuration.inSeconds),
            sessionDurationSec: session.sessionDuration.inSeconds,
            caloriesBurned: Value(session.caloriesBurned),
            caloriesEstimated: Value(session.caloriesEstimated),
            clientId: Value(generateClientId()),
            synced: const Value(false),
            updatedAt: now,
          ),
        );
  }

  @override
  Stream<List<WorkoutSessionRecord>> watchSessions() {
    final query = _database.select(_database.workoutSessions)
      ..orderBy([
        (row) => OrderingTerm(expression: row.endedAt, mode: OrderingMode.desc),
        (row) => OrderingTerm(expression: row.id, mode: OrderingMode.desc),
      ]);

    return query.watch().map((rows) => rows.map(_toRecord).toList());
  }

  @override
  Future<List<WorkoutSessionRecord>> getSessions() async {
    final query = _database.select(_database.workoutSessions)
      ..orderBy([
        (row) => OrderingTerm(expression: row.endedAt, mode: OrderingMode.desc),
        (row) => OrderingTerm(expression: row.id, mode: OrderingMode.desc),
      ]);

    final rows = await query.get();
    return rows.map(_toRecord).toList();
  }

  @override
  Future<void> deleteSession(int id) {
    return (_database.delete(
      _database.workoutSessions,
    )..where((row) => row.id.equals(id))).go();
  }

  WorkoutSessionRecord _toRecord(WorkoutSession row) {
    WorkoutExercise? matched;
    for (final value in WorkoutExercise.values) {
      if (value.name == row.exerciseType) {
        matched = value;
        break;
      }
    }

    String? customId;
    String? customName;
    if (matched == null) {
      final info = findExerciseInfoByKey(row.exerciseType);
      customId = info?.id ?? row.exerciseType;
      customName = info?.name ?? _humanizeSlug(row.exerciseType);
    }

    return WorkoutSessionRecord(
      id: row.id,
      exercise: matched ?? WorkoutExercise.squat,
      customExerciseId: customId,
      customExerciseName: customName,
      startedAt: row.startedAt,
      endedAt: row.endedAt,
      reps: row.reps,
      plankDuration: Duration(seconds: row.plankDurationSec),
      sessionDuration: Duration(seconds: row.sessionDurationSec),
      caloriesBurned: row.caloriesBurned,
      caloriesEstimated: row.caloriesEstimated,
      synced: row.synced,
      updatedAt: row.updatedAt,
    );
  }
}
