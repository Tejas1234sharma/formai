import '../entities/user_profile.dart';

/// Persistence contract for the offline user profile.
abstract interface class ProfileRepository {
  /// Watches the saved profile (`null` until the user saves one).
  Stream<UserProfile?> watchProfile();

  /// Reads the saved profile once (`null` if not set).
  Future<UserProfile?> getProfile();

  /// Creates or updates the single local profile record.
  Future<void> saveProfile(UserProfile profile);
}
