import '../../../profile/domain/entities/user_profile.dart';

abstract class AuthRepository {
  /// Authenticates with email and password, returning the resolved [UserProfile].
  Future<UserProfile> login({
    required String email,
    required String password,
  });

  /// Registers a new user with Supabase Auth and creates their profile.
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  });

  /// Logs out the currently authenticated user session.
  Future<void> logout();

  /// Retrieves the current authenticated user profile, or null if unauthenticated.
  Future<UserProfile?> getCurrentUser();
}
