import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/auth/data/repositories/drift_local_sync_store.dart';
import 'package:form_ai/features/auth/domain/entities/auth_user.dart';
import 'package:form_ai/features/auth/domain/entities/sync_models.dart';
import 'package:form_ai/features/auth/domain/repositories/local_sync_store.dart';
import 'package:form_ai/features/auth/domain/repositories/remote_sync_data_source.dart';
import 'package:form_ai/features/auth/domain/usecases/auth_validator.dart';
import 'package:form_ai/features/auth/domain/usecases/cloud_sync_service.dart';
import 'package:form_ai/features/history/data/datasources/app_database.dart'
    as db;
import 'package:form_ai/features/profile/domain/entities/user_profile.dart';
import 'package:form_ai/features/workout/domain/entities/workout_exercise.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart';

class FakeLocalSyncStore implements LocalSyncStore {
  FakeLocalSyncStore({
    List<SyncWorkoutSession>? sessions,
    this.profile,
  }) : sessions = List.of(sessions ?? const []);

  final List<SyncWorkoutSession> sessions;
  SyncUserProfile? profile;
  int _nextClientSeq = 1;

  @override
  Future<List<SyncWorkoutSession>> getUnsyncedSessions() async =>
      sessions.where((s) => !s.synced).toList();

  @override
  Future<Map<String, SyncWorkoutSession>> getAllSessionsByClientId() async => {
    for (final s in sessions)
      if (s.clientId.isNotEmpty) s.clientId: s,
  };

  @override
  Future<String> ensureSessionClientId(int localId) async {
    final idx = sessions.indexWhere((s) => s.localId == localId);
    final generated = 'gen-${_nextClientSeq++}';
    if (idx != -1) {
      final s = sessions[idx];
      sessions[idx] = SyncWorkoutSession(
        localId: s.localId,
        clientId: generated,
        exercise: s.exercise,
        startedAt: s.startedAt,
        endedAt: s.endedAt,
        reps: s.reps,
        plankDurationSec: s.plankDurationSec,
        sessionDurationSec: s.sessionDurationSec,
        caloriesBurned: s.caloriesBurned,
        caloriesEstimated: s.caloriesEstimated,
        updatedAt: s.updatedAt,
        synced: s.synced,
      );
    }
    return generated;
  }

  @override
  Future<void> markSessionsSynced(List<int> localIds) async {
    for (var i = 0; i < sessions.length; i++) {
      final s = sessions[i];
      if (localIds.contains(s.localId)) {
        sessions[i] = SyncWorkoutSession(
          localId: s.localId,
          clientId: s.clientId,
          exercise: s.exercise,
          startedAt: s.startedAt,
          endedAt: s.endedAt,
          reps: s.reps,
          plankDurationSec: s.plankDurationSec,
          sessionDurationSec: s.sessionDurationSec,
          caloriesBurned: s.caloriesBurned,
          caloriesEstimated: s.caloriesEstimated,
          updatedAt: s.updatedAt,
          synced: true,
        );
      }
    }
  }

  @override
  Future<void> upsertRemoteSession(SyncWorkoutSession remote) async {
    final idx = sessions.indexWhere((s) => s.clientId == remote.clientId);
    final stored = SyncWorkoutSession(
      localId: idx == -1 ? sessions.length + 1 : sessions[idx].localId,
      clientId: remote.clientId,
      exercise: remote.exercise,
      startedAt: remote.startedAt,
      endedAt: remote.endedAt,
      reps: remote.reps,
      plankDurationSec: remote.plankDurationSec,
      sessionDurationSec: remote.sessionDurationSec,
      caloriesBurned: remote.caloriesBurned,
      caloriesEstimated: remote.caloriesEstimated,
      updatedAt: remote.updatedAt,
      synced: true,
    );
    if (idx == -1) {
      sessions.add(stored);
    } else {
      sessions[idx] = stored;
    }
  }

  @override
  Future<SyncUserProfile?> getLocalProfile() async => profile;

  @override
  Future<void> markProfileSynced() async {
    final p = profile;
    if (p == null) return;
    profile = SyncUserProfile(
      name: p.name,
      age: p.age,
      heightCm: p.heightCm,
      weightKg: p.weightKg,
      goal: p.goal,
      updatedAt: p.updatedAt,
      synced: true,
    );
  }

  @override
  Future<void> upsertRemoteProfile(SyncUserProfile remote) async {
    profile = SyncUserProfile(
      name: remote.name,
      age: remote.age,
      heightCm: remote.heightCm,
      weightKg: remote.weightKg,
      goal: remote.goal,
      updatedAt: remote.updatedAt,
      synced: true,
    );
  }

  @override
  Future<int> getPendingCount() async {
    final pendingSessions = sessions.where((s) => !s.synced).length;
    final pendingProfile = (profile != null && !profile!.synced) ? 1 : 0;
    return pendingSessions + pendingProfile;
  }
}

class FakeRemoteSyncDataSource implements RemoteSyncDataSource {
  FakeRemoteSyncDataSource({
    List<SyncWorkoutSession>? sessions,
    this.profile,
    this.shouldFail = false,
  }) : sessions = List.of(sessions ?? const []);

  final List<SyncWorkoutSession> sessions;
  SyncUserProfile? profile;
  bool shouldFail;
  final List<SyncWorkoutSession> pushedSessions = [];
  int pushProfileCalls = 0;

  @override
  Future<void> pushWorkoutSessions({
    required String userId,
    required List<SyncWorkoutSession> sessions,
  }) async {
    if (shouldFail) throw Exception('Network offline');
    pushedSessions.addAll(sessions);
    for (final s in sessions) {
      final idx = this.sessions.indexWhere((e) => e.clientId == s.clientId);
      if (idx == -1) {
        this.sessions.add(s);
      } else {
        this.sessions[idx] = s;
      }
    }
  }

  @override
  Future<List<SyncWorkoutSession>> fetchWorkoutSessions({
    required String userId,
  }) async {
    if (shouldFail) throw Exception('Network offline');
    return List.of(sessions);
  }

  @override
  Future<void> upsertProfile({
    required String userId,
    required SyncUserProfile profile,
  }) async {
    if (shouldFail) throw Exception('Network offline');
    pushProfileCalls++;
    this.profile = profile;
  }

  @override
  Future<SyncUserProfile?> fetchProfile({required String userId}) async {
    if (shouldFail) throw Exception('Network offline');
    return profile;
  }
}

void main() {
  const user = AuthUser(id: 'user-1', email: 'test@example.com');
  final t0 = DateTime.utc(2026, 12, 22, 10, 0);
  final t1 = DateTime.utc(2026, 12, 22, 11, 0);

  group('CloudSyncService', () {
    test('pushes unsynced sessions and profile and marks them synced', () async {
      final local = FakeLocalSyncStore(
        sessions: [
          SyncWorkoutSession(
            localId: 1,
            clientId: '',
            exercise: WorkoutExercise.squat,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 4)),
            reps: 15,
            plankDurationSec: 0,
            sessionDurationSec: 240,
            caloriesBurned: 23.3,
            updatedAt: t0,
            synced: false,
          ),
        ],
        profile: SyncUserProfile(
          name: 'Aarav',
          age: 24,
          heightCm: 175,
          weightKg: 70,
          goal: FitnessGoal.buildMuscle,
          updatedAt: t0,
          synced: false,
        ),
      );
      final remote = FakeRemoteSyncDataSource();
      final service = CloudSyncService(
        localStore: local,
        remoteSource: remote,
        now: () => t1,
      );

      final result = await service.sync(user: user);

      expect(result.status, SyncStatus.synced);
      expect(result.pendingCount, 0);
      expect(result.lastSyncedAt, t1);
      expect(remote.pushedSessions, hasLength(1));
      expect(remote.pushedSessions.single.clientId, isNotEmpty);
      expect(local.sessions.single.synced, isTrue);
      expect(remote.pushProfileCalls, 1);
      expect(local.profile!.synced, isTrue);
    });

    test('pulls newer remote session & profile and keeps newer local', () async {
      final local = FakeLocalSyncStore(
        sessions: [
          SyncWorkoutSession(
            localId: 1,
            clientId: 'shared-1',
            exercise: WorkoutExercise.pushUp,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 3)),
            reps: 10,
            plankDurationSec: 0,
            sessionDurationSec: 180,
            updatedAt: t0,
            synced: true,
          ),
          SyncWorkoutSession(
            localId: 2,
            clientId: 'local-newer',
            exercise: WorkoutExercise.squat,
            startedAt: t1,
            endedAt: t1.add(const Duration(minutes: 5)),
            reps: 25,
            plankDurationSec: 0,
            sessionDurationSec: 300,
            updatedAt: t1,
            synced: true,
          ),
        ],
        profile: SyncUserProfile(
          name: 'Old Name',
          age: 24,
          heightCm: 175,
          weightKg: 70,
          goal: FitnessGoal.stayFit,
          updatedAt: t0,
          synced: true,
        ),
      );

      final remote = FakeRemoteSyncDataSource(
        sessions: [
          // Newer than local 'shared-1' -> should overwrite local.
          SyncWorkoutSession(
            clientId: 'shared-1',
            exercise: WorkoutExercise.pushUp,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 3)),
            reps: 18,
            plankDurationSec: 0,
            sessionDurationSec: 180,
            updatedAt: t1,
            synced: true,
          ),
          // Older than local 'local-newer' -> must NOT overwrite local.
          SyncWorkoutSession(
            clientId: 'local-newer',
            exercise: WorkoutExercise.squat,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 5)),
            reps: 12,
            plankDurationSec: 0,
            sessionDurationSec: 300,
            updatedAt: t0,
            synced: true,
          ),
          // Brand new remote session -> should insert locally.
          SyncWorkoutSession(
            clientId: 'remote-new',
            exercise: WorkoutExercise.plank,
            startedAt: t1,
            endedAt: t1.add(const Duration(seconds: 60)),
            reps: 0,
            plankDurationSec: 60,
            sessionDurationSec: 60,
            updatedAt: t1,
            synced: true,
          ),
        ],
        profile: SyncUserProfile(
          name: 'New Name',
          age: 25,
          heightCm: 175,
          weightKg: 68,
          goal: FitnessGoal.loseFat,
          updatedAt: t1,
          synced: true,
        ),
      );

      final service = CloudSyncService(localStore: local, remoteSource: remote);
      final result = await service.sync(user: user);

      expect(result.status, SyncStatus.synced);
      expect(local.sessions, hasLength(3));
      expect(
        local.sessions.firstWhere((s) => s.clientId == 'shared-1').reps,
        18,
      );
      expect(
        local.sessions.firstWhere((s) => s.clientId == 'local-newer').reps,
        25,
      );
      expect(
        local.sessions.any((s) => s.clientId == 'remote-new'),
        isTrue,
      );
      expect(local.profile!.name, 'New Name');
      expect(local.profile!.weightKg, 68);
    });

    test('offline failure keeps rows pending without throwing', () async {
      final local = FakeLocalSyncStore(
        sessions: [
          SyncWorkoutSession(
            localId: 1,
            clientId: 'c1',
            exercise: WorkoutExercise.squat,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 2)),
            reps: 10,
            plankDurationSec: 0,
            sessionDurationSec: 120,
            updatedAt: t0,
            synced: false,
          ),
        ],
      );
      final remote = FakeRemoteSyncDataSource(shouldFail: true);
      final service = CloudSyncService(localStore: local, remoteSource: remote);

      final result = await service.sync(user: user);

      expect(result.status, SyncStatus.pending);
      expect(result.pendingCount, 1);
      expect(result.errorMessage, isNotNull);
      expect(local.sessions.single.synced, isFalse);
    });

    test('logged-out user stays offline without hitting remote', () async {
      final local = FakeLocalSyncStore();
      final remote = FakeRemoteSyncDataSource(shouldFail: true);
      final service = CloudSyncService(localStore: local, remoteSource: remote);

      final result = await service.sync(user: null);

      expect(result.status, SyncStatus.offline);
      expect(result.pendingCount, 0);
    });
  });

  group('AuthValidator', () {
    test('validates email and password cleanly', () {
      expect(AuthValidator.validateEmail(''), isNotNull);
      expect(AuthValidator.validateEmail('not-an-email'), isNotNull);
      expect(AuthValidator.validateEmail('user@example.com'), isNull);

      expect(AuthValidator.validatePassword(''), isNotNull);
      expect(AuthValidator.validatePassword('12345'), isNotNull);
      expect(AuthValidator.validatePassword('123456'), isNull);
    });
  });

  group('Drift v3 -> v4 migration', () {
    test('adds client_id and profile synced flag without data loss', () async {
      final rawDb = sqlite3.openInMemory();
      final ts = DateTime(2026, 12, 22, 8, 0).millisecondsSinceEpoch ~/ 1000;
      rawDb.execute('''
        CREATE TABLE workout_sessions (
          id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
          exercise_type TEXT NOT NULL,
          started_at INTEGER NOT NULL,
          ended_at INTEGER NOT NULL,
          reps INTEGER NOT NULL DEFAULT 0,
          plank_duration_sec INTEGER NOT NULL DEFAULT 0,
          session_duration_sec INTEGER NOT NULL,
          synced INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL,
          calories_burned REAL,
          calories_estimated INTEGER NOT NULL DEFAULT 0
        );
      ''');
      rawDb.execute('''
        CREATE TABLE scheduled_workouts (
          weekday INTEGER NOT NULL PRIMARY KEY,
          workout_type TEXT NOT NULL,
          target_value INTEGER,
          reminder_hour INTEGER,
          reminder_minute INTEGER,
          updated_at INTEGER NOT NULL
        );
      ''');
      rawDb.execute('''
        CREATE TABLE user_profiles (
          id INTEGER NOT NULL PRIMARY KEY DEFAULT 1,
          name TEXT NOT NULL,
          age INTEGER NOT NULL,
          height_cm REAL NOT NULL,
          weight_kg REAL NOT NULL,
          fitness_goal TEXT NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''');
      rawDb.execute(
        '''
        INSERT INTO workout_sessions (
          exercise_type, started_at, ended_at, reps,
          plank_duration_sec, session_duration_sec, synced, updated_at,
          calories_burned, calories_estimated
        ) VALUES ('squat', $ts, ${ts + 120}, 12, 0, 120, 0, $ts, 11.6, 0);
        ''',
      );
      rawDb.execute(
        '''
        INSERT INTO user_profiles (
          id, name, age, height_cm, weight_kg, fitness_goal, updated_at
        ) VALUES (1, 'Kiran', 27, 172, 68, 'stayFit', $ts);
        ''',
      );
      rawDb.execute('PRAGMA user_version = 3;');

      final migrated = db.AppDatabase(
        NativeDatabase.opened(rawDb, closeUnderlyingOnClose: true),
      );
      addTearDown(migrated.close);

      final store = DriftLocalSyncStore(migrated);
      final unsynced = await store.getUnsyncedSessions();
      expect(unsynced, hasLength(1));
      expect(unsynced.single.reps, 12);
      expect(unsynced.single.clientId, isEmpty);

      final profile = await store.getLocalProfile();
      expect(profile, isNotNull);
      expect(profile!.name, 'Kiran');
      expect(profile.synced, isFalse);

      expect(await store.getPendingCount(), 2);
    });
  });
}
