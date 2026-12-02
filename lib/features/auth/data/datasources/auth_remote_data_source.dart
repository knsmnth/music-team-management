import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../profile/data/models/user_profile_model.dart';
import '../../../profile/domain/entities/user_profile.dart';

abstract class AuthRemoteDataSource {
  Future<UserProfile> login({
    required String email,
    required String password,
  });

  Future<UserProfile> register({
    required String name,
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
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim()},
      );

      final user = response.user;
      if (user == null) {
        throw const ServerException(message: 'Registration failed: user could not be created.');
      }

      final profile = UserProfile(
        id: user.id,
        name: name.trim(),
        email: user.email ?? email.trim(),
        roles: const {},
      );

      // Create / upsert profile record in public.profiles table in Supabase
      try {
        final model = UserProfileModel.fromEntity(profile);
        await _client.from('profiles').upsert(
          model.toSupabaseJson(),
          onConflict: 'id',
        );
      } catch (_) {
        // Continue even if table upsert fails (e.g. database triggers or custom RLS policies)
      }

      return profile;
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Registration error: ${e.toString()}');
    }
  }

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
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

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
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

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
