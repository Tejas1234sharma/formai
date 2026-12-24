import '../entities/auth_user.dart';

/// Contract for optional email/password authentication.
abstract interface class AuthRepository {
  /// `false` when Supabase keys were not supplied via `--dart-define`.
  bool get isConfigured;

  /// Currently signed-in user, or `null` when logged out / offline-only.
  AuthUser? get currentUser;

  /// Emits auth state transitions (`null` on sign-out).
  Stream<AuthUser?> authStateChanges();

  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
  });

  /// Starts Google OAuth sign-in via Supabase.
  Future<void> signInWithGoogle();

  Future<void> signOut();
}
