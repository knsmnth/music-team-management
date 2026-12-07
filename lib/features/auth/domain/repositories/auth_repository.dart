import '../../../profile/domain/entities/user_profile.dart';
import '../entities/auth_registration_result.dart';
import '../entities/auth_session_event.dart';

abstract class AuthRepository {
  /// Stream of auth lifecycle events (password recovery, magic link sign-in, sign-out, link errors).
  Stream<AuthSessionEvent> get authEvents;

  /// Authenticates with email and password, returning the resolved [UserProfile].
  Future<UserProfile> login({
    required String email,
    required String password,
  });

  /// Registers a new user with Supabase Auth and returns whether email confirmation is required.
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  });

  /// Resends the signup email confirmation link to [email].
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  });

  /// Sends a password recovery email with an explicit platform redirect URL.
  Future<void> sendPasswordResetEmail({
    required String email,
    String? redirectTo,
  });

  /// Updates the password for the currently authenticated / recovery session
  /// and returns the resolved [UserProfile].
  Future<UserProfile> updatePassword({
    required String newPassword,
  });

  /// Verifies the user's [currentPassword] and updates it to [newPassword].
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  });

  /// Verifies a Supabase `token_hash` callback link (e.g. recovery or magic link).
  Future<void> verifyAuthTokenHash({
    required String tokenHash,
    required String type,
  });

  /// Logs out the currently authenticated user session.
  Future<void> logout();

  /// Retrieves the current authenticated user profile, or null if unauthenticated.
  Future<UserProfile?> getCurrentUser();
}
