import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../history/presentation/providers/history_providers.dart';
import '../../data/repositories/drift_profile_repository.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/profile_repository.dart';

part 'profile_providers.g.dart';

/// Offline repository abstraction for the user profile.
@Riverpod(keepAlive: true)
ProfileRepository profileRepository(Ref ref) {
  return DriftProfileRepository(ref.watch(appDatabaseProvider));
}

/// Live stream of the saved user profile (`null` until saved).
@riverpod
Stream<UserProfile?> userProfile(Ref ref) {
  return ref.watch(profileRepositoryProvider).watchProfile();
}

/// Handles saving the user profile.
@riverpod
class ProfileController extends _$ProfileController {
  @override
  void build() {}

  Future<void> saveProfile(UserProfile profile) async {
    final repo = ref.read(profileRepositoryProvider);
    await repo.saveProfile(profile);
  }
}
