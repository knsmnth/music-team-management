import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/entities/auth_registration_result.dart';
import '../../domain/entities/auth_session_event.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return SupabaseAuthRemoteDataSource();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final remoteDataSource = ref.watch(authRemoteDataSourceProvider);
  return AuthRepositoryImpl(remoteDataSource: remoteDataSource);
});

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepositoryImpl({required AuthRemoteDataSource remoteDataSource})
      : _remoteDataSource = remoteDataSource;

  @override
  Stream<AuthSessionEvent> get authEvents => _remoteDataSource.authEvents;

  @override
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    try {
      return await _remoteDataSource.register(
        name: name,
        email: email,
        password: password,
        emailRedirectTo: emailRedirectTo,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  }) async {
    try {
      await _remoteDataSource.resendSignupConfirmationEmail(
        email: email,
        emailRedirectTo: emailRedirectTo,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    try {
      return await _remoteDataSource.login(email: email, password: password);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    String? redirectTo,
  }) async {
    try {
      await _remoteDataSource.sendPasswordResetEmail(
        email: email,
        redirectTo: redirectTo,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserProfile> updatePassword({
    required String newPassword,
  }) async {
    try {
      return await _remoteDataSource.updatePassword(newPassword: newPassword);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await _remoteDataSource.changePassword(
        email: email,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> verifyAuthTokenHash({
    required String tokenHash,
    required String type,
  }) async {
    try {
      await _remoteDataSource.verifyAuthTokenHash(
        tokenHash: tokenHash,
        type: type,
      );
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _remoteDataSource.logout();
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    } catch (e) {
      throw ServerFailure(e.toString());
    }
  }

  @override
  Future<UserProfile?> getCurrentUser() async {
    try {
      return await _remoteDataSource.getCurrentUser();
    } catch (_) {
      return null;
    }
  }
}
