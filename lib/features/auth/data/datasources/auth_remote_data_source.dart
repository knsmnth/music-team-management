import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../profile/domain/entities/user_profile.dart';

abstract class AuthRemoteDataSource {
  Future<UserProfile> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  Future<UserProfile?> getCurrentUser();
}

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  final SupabaseClient _client;

  SupabaseAuthRemoteDataSource({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        throw const ServerException(message: 'Login failed: user not found.');
      }

      // Query the user's role profile from public.profiles table
      final profileData = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profileData != null) {
        return UserProfile.fromJson(Map<String, dynamic>.from(profileData));
      }

      // Fallback if profile row is being created asynchronously
      final userName = user.userMetadata?['name'] as String? ?? email.split('@').first;
      return UserProfile(
        id: user.id,
        name: userName,
        email: user.email ?? email,
        roles: const {},
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Authentication error: ${e.toString()}');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      throw ServerException(message: 'Logout failed: ${e.toString()}');
    }
  }

  @override
  Future<UserProfile?> getCurrentUser() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return null;

      final profileData = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (profileData != null) {
        return UserProfile.fromJson(Map<String, dynamic>.from(profileData));
      }

      return UserProfile(
        id: user.id,
        name: user.userMetadata?['name'] as String? ?? user.email ?? 'User',
        email: user.email ?? '',
        roles: const {},
      );
    } catch (e) {
      return null;
    }
  }
}
