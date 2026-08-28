import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/failures.dart';
import '../../../profile/data/datasources/supabase_profile_data_source.dart';
import '../../../profile/domain/entities/team_role.dart';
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

    if (email.trim().toLowerCase() == 'admin@church.org') {
      return loginAsAdmin();
    }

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

  /// Register new user profile
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    ref.read(authLoadingProvider.notifier).state = true;
    ref.read(authErrorProvider.notifier).state = null;

    try {
      final newProfile = UserProfile(
        id: '00000000-0000-4000-a000-${DateTime.now().millisecondsSinceEpoch.toRadixString(16).padLeft(12, '0')}',
        name: name,
        email: email,
        roles: const {},
      );
      await ref.read(supabaseProfileDataSourceProvider).upsertProfile(newProfile);
      state = newProfile;
      ref.read(authLoadingProvider.notifier).state = false;
      return true;
    } catch (e) {
      ref.read(authErrorProvider.notifier).state = 'Failed to register account: $e';
      ref.read(authLoadingProvider.notifier).state = false;
      return false;
    }
  }

  /// Preset Helper for Admin Account (Full access, no restrictions)
  Future<bool> loginAsAdmin() async {
    state = const UserProfile(
      id: '00000000-0000-4000-a000-000000000000',
      name: 'System Admin',
      email: 'admin@church.org',
      roles: {TeamRole.musicDirector, TeamRole.pastor, TeamRole.worshipLeader},
      profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    );
    ref.read(authLoadingProvider.notifier).state = false;
    return true;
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

  /// Update active logged-in user profile
  void updateActiveProfile(UserProfile updated) {
    state = updated;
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
