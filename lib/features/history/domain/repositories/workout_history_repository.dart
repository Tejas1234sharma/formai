import '../entities/workout_session_record.dart';

/// Repository contract for workout history storage.
///
/// The UI depends solely on this interface so Supabase sync can be layered in
/// later without changing presentation code.
abstract interface class WorkoutHistoryRepository {
  /// Persists a completed session and returns its assigned local ID.
  Future<int> saveSession(NewWorkoutSession session);

  /// Streams all saved sessions ordered newest-first.
  Stream<List<WorkoutSessionRecord>> watchSessions();

  /// Fetches all saved sessions ordered newest-first.
  Future<List<WorkoutSessionRecord>> getSessions();

  /// Deletes a saved session by [id].
  Future<void> deleteSession(int id);
}
