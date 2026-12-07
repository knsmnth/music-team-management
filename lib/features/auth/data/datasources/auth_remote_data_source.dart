import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../profile/data/models/user_profile_model.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/entities/auth_callback_info.dart';
import '../../domain/entities/auth_registration_result.dart';
import '../../domain/entities/auth_session_event.dart';

abstract class AuthRemoteDataSource {
  Stream<AuthSessionEvent> get authEvents;

  Future<UserProfile> login({
    required String email,
    required String password,
  });

  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  });

  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  });

  Future<void> sendPasswordResetEmail({
    required String email,
    String? redirectTo,
  });

  Future<UserProfile> updatePassword({
    required String newPassword,
  });

  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  });

  Future<void> verifyAuthTokenHash({
    required String tokenHash,
    required String type,
  });

  Future<void> logout();

  Future<UserProfile?> getCurrentUser();
}

class SupabaseAuthRemoteDataSource implements AuthRemoteDataSource {
  final SupabaseClient _client;

  SupabaseAuthRemoteDataSource({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  @override
  Stream<AuthSessionEvent> get authEvents {
    return _client.auth.onAuthStateChange.transform(
      StreamTransformer<AuthState, AuthSessionEvent>.fromHandlers(
        handleData: (authState, sink) {
          switch (authState.event) {
            case AuthChangeEvent.passwordRecovery:
              sink.add(const AuthSessionEvent.passwordRecovery());
            case AuthChangeEvent.signedIn:
              sink.add(const AuthSessionEvent.signedIn());
            case AuthChangeEvent.signedOut:
              sink.add(const AuthSessionEvent.signedOut());
            case AuthChangeEvent.userUpdated:
              sink.add(const AuthSessionEvent.userUpdated());
            default:
              break;
          }
        },
        handleError: (error, stackTrace, sink) {
          final friendly = error is AuthException
              ? AuthCallbackInfo.formatAuthCallbackError(
                  error: error.code,
                  errorCode: error.statusCode,
                  errorDescription: error.message,
                )
              : AuthCallbackInfo.formatAuthCallbackError(
                  errorDescription: error.toString(),
                );
          sink.add(AuthSessionEvent.authError(friendly));
        },
      ),
    );
  }

  @override
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: emailRedirectTo,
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

      final requiresEmailConfirmation = response.session == null;

      // Upsert public.profiles when an authenticated session is available
      if (!requiresEmailConfirmation) {
        try {
          final model = UserProfileModel.fromEntity(profile);
          await _client.from('profiles').upsert(
            model.toSupabaseJson(),
            onConflict: 'id',
          );
        } catch (_) {
          // Continue even if table upsert fails (e.g. database triggers or custom RLS policies)
        }
      }

      return AuthRegistrationResult(
        user: profile,
        requiresEmailConfirmation: requiresEmailConfirmation,
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Registration error: ${e.toString()}');
    }
  }

  @override
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  }) async {
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
        emailRedirectTo: emailRedirectTo,
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } catch (e) {
      throw ServerException(
        message: 'Failed to resend confirmation email: ${e.toString()}',
      );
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

      // Fallback if profile row does not yet exist (e.g., first login after email confirmation)
      final userName = user.userMetadata?['name'] as String? ?? email.split('@').first;
      final newProfile = UserProfile(
        id: user.id,
        name: userName,
        email: user.email ?? email,
        roles: const {},
      );
      try {
        final model = UserProfileModel.fromEntity(newProfile);
        await _client.from('profiles').upsert(
          model.toSupabaseJson(),
          onConflict: 'id',
        );
      } catch (_) {}
      return newProfile;
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Authentication error: ${e.toString()}');
    }
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    String? redirectTo,
  }) async {
    try {
      await _client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: redirectTo,
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } catch (e) {
      throw ServerException(message: 'Failed to send password reset email: ${e.toString()}');
    }
  }

  @override
  Future<UserProfile> updatePassword({
    required String newPassword,
  }) async {
    try {
      final response = await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      final user = response.user ?? _client.auth.currentUser;
      if (user == null) {
        throw const ServerException(
          message: 'Your recovery session has expired. Please request a new reset link.',
        );
      }

      final profile = await getCurrentUser();
      if (profile != null) {
        return profile;
      }

      return UserProfile(
        id: user.id,
        name: user.userMetadata?['name'] as String? ?? user.email ?? 'User',
        email: user.email ?? '',
        roles: const {},
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Failed to update password: ${e.toString()}');
    }
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      // Re-authenticate first to prove the user knows their current password.
      try {
        await _client.auth.signInWithPassword(
          email: email.trim(),
          password: currentPassword,
        );
      } on AuthException catch (e) {
        final msg = e.message.toLowerCase();
        if (msg.contains('invalid login credentials') || msg.contains('invalid')) {
          throw const ServerException(message: 'Current password is incorrect.');
        }
        throw ServerException(message: e.message);
      }

      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
    } on AuthException catch (e) {
      throw ServerException(message: e.message);
    } on ServerException {
      rethrow;
    } catch (e) {
      throw ServerException(message: 'Failed to change password: ${e.toString()}');
    }
  }

  @override
  Future<void> verifyAuthTokenHash({
    required String tokenHash,
    required String type,
  }) async {
    try {
      final otpType = _mapOtpType(type);
      await _client.auth.verifyOTP(
        tokenHash: tokenHash,
        type: otpType,
      );
    } on AuthException catch (e) {
      throw ServerException(
        message: AuthCallbackInfo.formatAuthCallbackError(
          error: e.code,
          errorCode: e.statusCode,
          errorDescription: e.message,
        ),
      );
    } catch (e) {
      throw ServerException(
        message: AuthCallbackInfo.formatAuthCallbackError(
          errorDescription: e.toString(),
        ),
      );
    }
  }

  OtpType _mapOtpType(String rawType) {
    switch (rawType.toLowerCase()) {
      case 'recovery':
        return OtpType.recovery;
      case 'magiclink':
        return OtpType.magiclink;
      case 'signup':
        return OtpType.signup;
      case 'email_change':
        return OtpType.emailChange;
      case 'invite':
        return OtpType.invite;
      case 'email':
      default:
        return OtpType.email;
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

      final fallbackProfile = UserProfile(
        id: user.id,
        name: user.userMetadata?['name'] as String? ?? user.email ?? 'User',
        email: user.email ?? '',
        roles: const {},
      );
      try {
        final model = UserProfileModel.fromEntity(fallbackProfile);
        await _client.from('profiles').upsert(
          model.toSupabaseJson(),
          onConflict: 'id',
        );
      } catch (_) {}
      return fallbackProfile;
    } catch (e) {
      return null;
    }
  }
}
