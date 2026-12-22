import 'package:drift/drift.dart';

import '../../../history/data/datasources/app_database.dart' as db;
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

/// Drift-backed single-row (`id = 1`) implementation of [ProfileRepository].
class DriftProfileRepository implements ProfileRepository {
  DriftProfileRepository(this._database);

  static const int _profileId = 1;

  final db.AppDatabase _database;

  @override
  Stream<UserProfile?> watchProfile() {
    final query = _database.select(_database.userProfiles)
      ..where((row) => row.id.equals(_profileId));
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _toDomain(row),
    );
  }

  @override
  Future<UserProfile?> getProfile() async {
    final query = _database.select(_database.userProfiles)
      ..where((row) => row.id.equals(_profileId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toDomain(row);
  }

  @override
  Future<void> saveProfile(UserProfile profile) {
    return _database
        .into(_database.userProfiles)
        .insertOnConflictUpdate(
          db.UserProfilesCompanion.insert(
            id: const Value(_profileId),
            name: profile.name.trim(),
            age: profile.age,
            heightCm: profile.heightCm,
            weightKg: profile.weightKg,
            fitnessGoal: profile.goal.name,
            synced: const Value(false),
            updatedAt: profile.updatedAt,
          ),
        );
  }

  UserProfile _toDomain(db.UserProfile row) {
    final goal = FitnessGoal.values.firstWhere(
      (item) => item.name == row.fitnessGoal,
      orElse: () => FitnessGoal.stayFit,
    );
    return UserProfile(
      name: row.name,
      age: row.age,
      heightCm: row.heightCm,
      weightKg: row.weightKg,
      goal: goal,
      updatedAt: row.updatedAt,
    );
  }
}
