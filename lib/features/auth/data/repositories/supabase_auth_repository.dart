import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';

/// [AuthRepository] backed by Supabase Auth.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final sb.SupabaseClient _client;

  @override
  bool get isConfigured => true;

  @override
  AuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() {
    return _client.auth.onAuthStateChange.map(
      (event) => _mapUser(event.session?.user),
    );
  }

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthFailure('Could not sign in. Please try again.');
      }
      return user;
    } on sb.AuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.message));
    } catch (_) {
      throw const AuthFailure(
        'Could not reach the server. Check your internet connection and try again.',
      );
    }
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      final user = _mapUser(response.user);
      if (user == null) {
        throw const AuthFailure(
          'Account created. Please check your email to confirm your account.',
        );
      }
      return user;
    } on sb.AuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.message));
    } catch (_) {
      throw const AuthFailure(
        'Could not reach the server. Check your internet connection and try again.',
      );
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      final launched = await _client.auth.signInWithOAuth(
        sb.OAuthProvider.google,
        redirectTo: 'io.formai.app://login-callback',
      );
      if (!launched) {
        throw const AuthFailure(
          'Could not open Google sign-in. Please try again.',
        );
      }
    } on AuthFailure {
      rethrow;
    } on sb.AuthException catch (e) {
      throw AuthFailure(_friendlyAuthMessage(e.message));
    } catch (_) {
      throw const AuthFailure(
        'Could not start Google sign-in. Check your internet connection and try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      throw const AuthFailure('Could not sign out right now. Please try again.');
    }
  }

  AuthUser? _mapUser(sb.User? user) {
    if (user == null) return null;
    return AuthUser(id: user.id, email: user.email ?? '');
  }

  String _friendlyAuthMessage(String raw) {
    final lower = raw.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Incorrect email or password.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Please confirm your email address before signing in.';
    }
    if (lower.contains('password should be at least')) {
      return 'Password must be at least 6 characters.';
    }
    return raw;
  }
}

/// Offline-only fallback when Supabase `--dart-define` keys are missing.
class OfflineAuthRepository implements AuthRepository {
  const OfflineAuthRepository();

  @override
  bool get isConfigured => false;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => const Stream<AuthUser?>.empty();

  @override
  Future<AuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    throw const AuthFailure(
      'Cloud sync is not configured in this build. The app works fully offline.',
    );
  }

  @override
  Future<AuthUser> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    throw const AuthFailure(
      'Cloud sync is not configured in this build. The app works fully offline.',
    );
  }

  @override
  Future<void> signInWithGoogle() async {
    throw const AuthFailure(
      'Cloud sync is not configured in this build. Tap "Continue as Guest" to use Kinetiq offline.',
    );
  }

  @override
  Future<void> signOut() async {}
}
