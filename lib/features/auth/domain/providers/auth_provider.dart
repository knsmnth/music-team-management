import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/failures.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../repositories/auth_repository.dart';

/// Loading state for authentication operations
final authLoadingProvider = StateProvider<bool>((ref) => false);

/// Error state containing recent authentication failure messages
final authErrorProvider = StateProvider<String?>((ref) => null);

class AuthNotifier extends Notifier<UserProfile?> {
  late final AuthRepository _repository;

  @override
  UserProfile? build() {
    _repository = ref.watch(authRepositoryProvider);
    // Initial check for existing active session
    _checkInitialAuth();
    return null;
  }

  Future<void> _checkInitialAuth() async {
    final user = await _repository.getCurrentUser();
    if (user != null) {
      state = user;
    }
  }

  /// Real Supabase authentication with email and password
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    ref.read(authLoadingProvider.notifier).state = true;
    ref.read(authErrorProvider.notifier).state = null;

    try {
      final user = await _repository.login(email: email, password: password);
      state = user;
      ref.read(authLoadingProvider.notifier).state = false;
      return true;
    } on Failure catch (e) {
      ref.read(authErrorProvider.notifier).state = e.message;
      ref.read(authLoadingProvider.notifier).state = false;
      return false;
    } catch (e) {
      ref.read(authErrorProvider.notifier).state = 'An unexpected error occurred. Please try again.';
      ref.read(authLoadingProvider.notifier).state = false;
      return false;
    }
  }

  /// Preset Helper for Pastor Alex (Music Director)
  Future<bool> loginAsMusicDirector() async {
    return login(email: 'alex@church.org', password: 'alex123');
  }

  /// Preset Helper for Sarah Smith (Worship Leader)
  Future<bool> loginAsWorshipLeader() async {
    return login(email: 'sarah@church.org', password: 'sarah123');
  }

  /// Preset Helper for David Lee (Standard Member / Musician)
  Future<bool> loginAsStandardMember() async {
    return login(email: 'david@church.org', password: 'david123');
  }

  /// Log out from Supabase session
  Future<void> logout() async {
    ref.read(authLoadingProvider.notifier).state = true;
    try {
      await _repository.logout();
    } finally {
      state = null;
      ref.read(authLoadingProvider.notifier).state = false;
      ref.read(authErrorProvider.notifier).state = null;
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, UserProfile?>(AuthNotifier.new);
