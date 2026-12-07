import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/local_user_cache_service.dart';
import '../../../notifications/domain/services/role_assignment_notification_service.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../entities/auth_callback_info.dart';
import '../entities/auth_session_event.dart';
import '../repositories/auth_repository.dart';

/// Optional preloaded cached user injected at startup to avoid an initial route flash.
final initialCachedUserProvider = Provider<UserProfile?>((ref) => null);

/// Initial auth callback parameters captured on Web before Supabase clears URL query/hash params.
final initialAuthCallbackInfoProvider = Provider<AuthCallbackInfo>(
  (ref) => const AuthCallbackInfo.none(),
);

/// True when startup already established a Supabase password recovery session.
final initialPasswordRecoveryModeProvider = Provider<bool>((ref) => false);

/// Loading state for authentication operations
final authLoadingProvider = StateProvider<bool>((ref) => false);

/// Error state containing recent authentication failure messages
final authErrorProvider = StateProvider<String?>((ref) => null);

/// True while the user has landed via a Supabase password recovery link and must set a new password.
final passwordRecoveryModeProvider = StateProvider<bool>(
  (ref) => ref.watch(initialPasswordRecoveryModeProvider),
);

/// Holds any error encountered while processing a password recovery or magic link callback.
final authCallbackErrorProvider = StateProvider<String?>(
  (ref) => ref.watch(initialAuthCallbackInfoProvider).errorMessage,
);

/// Holds the email address awaiting signup confirmation (`session == null` after `signUp`).
final pendingConfirmationEmailProvider = StateProvider<String?>((ref) => null);

/// Tracks a completed email confirmation (`signup`, `invite`, `email_change`)
/// so `/auth/callback` can display a confirmation success card before entering `/dashboard`.
final authCallbackSuccessTypeProvider = StateProvider<String?>((ref) => null);

class AuthNotifier extends Notifier<UserProfile?> {
  static const String _localAdminId = '00000000-0000-4000-a000-000000000000';

  late final AuthRepository _repository;
  StreamSubscription<AuthSessionEvent>? _authEventsSub;
  int _authEpoch = 0;
  bool _isDisposed = false;

  @override
  UserProfile? build() {
    _isDisposed = false;
    _authEventsSub?.cancel();
    _repository = ref.watch(authRepositoryProvider);
    final preloadedUser = ref.watch(initialCachedUserProvider);

    _authEventsSub = _repository.authEvents.listen((event) {
      unawaited(_handleAuthEvent(event));
    });

    ref.onDispose(() {
      _isDisposed = true;
      _authEventsSub?.cancel();
      _authEventsSub = null;
    });

    _checkInitialAuth(
      expectedEpoch: _authEpoch,
      hasPreloadedUser: preloadedUser != null,
    );
    return preloadedUser;
  }

  Future<void> _handleAuthEvent(AuthSessionEvent event) async {
    if (_isDisposed) return;

    switch (event.type) {
      case AuthSessionEventType.passwordRecovery:
        ref.read(authCallbackErrorProvider.notifier).state = null;
        ref.read(passwordRecoveryModeProvider.notifier).state = true;
        await _syncCurrentUserFromRemote();
      case AuthSessionEventType.signedIn:
        ref.read(authCallbackErrorProvider.notifier).state = null;
        await _syncCurrentUserFromRemote();
      case AuthSessionEventType.userUpdated:
        await _syncCurrentUserFromRemote();
      case AuthSessionEventType.signedOut:
        // Do not wipe a local preset Admin session that has no Supabase auth token.
        if (state?.id == _localAdminId) return;
        ref.read(passwordRecoveryModeProvider.notifier).state = false;
        await LocalUserCacheService.clearCache();
        if (_isDisposed) return;
        state = null;
      case AuthSessionEventType.authError:
        ref.read(authCallbackErrorProvider.notifier).state =
            event.message ?? 'Unable to verify this authentication link. Please request a new one.';
    }
  }

  Future<void> _syncCurrentUserFromRemote() async {
    final expectedEpoch = ++_authEpoch;
    try {
      final user = await _repository
          .getCurrentUser()
          .timeout(SupabaseConfig.requestTimeout);
      if (_isDisposed || _authEpoch != expectedEpoch) return;
      if (user != null) {
        state = user;
        await LocalUserCacheService.cacheUserProfile(user);
        _notifyMusicDirectorsIfUnassigned(user);
      }
    } catch (_) {}
  }

  /// Refreshes the active signed-in user's profile from Supabase so newly
  /// assigned roles take effect immediately without signing out.
  Future<UserProfile?> refreshCurrentUser() async {
    if (_isDisposed) return state;
    if (state?.id == _localAdminId) return state;

    final expectedEpoch = ++_authEpoch;
    try {
      final user = await _repository
          .getCurrentUser()
          .timeout(SupabaseConfig.requestTimeout);
      if (_isDisposed || _authEpoch != expectedEpoch) return state;
      if (user != null) {
        if (state != user) {
          state = user;
        }
        await LocalUserCacheService.cacheUserProfile(user);
        return user;
      }
    } catch (_) {}
    return state;
  }

  void _notifyMusicDirectorsIfUnassigned(UserProfile user) {
    if (_isDisposed || user.hasAssignedRole) return;
    try {
      final notifierService = ref.read(roleAssignmentNotificationServiceProvider);
      unawaited(notifierService.notifyMusicDirectorsOfNewMember(user));
    } catch (_) {}
  }

  Future<void> _checkInitialAuth({
    required int expectedEpoch,
    bool hasPreloadedUser = false,
  }) async {
    // 1. Restore locally cached profile if it wasn't preloaded in main()
    if (!hasPreloadedUser) {
      final cached = await LocalUserCacheService.getCachedUserProfile();
      if (_isDisposed || _authEpoch != expectedEpoch) return;
      if (cached != null) {
        state = cached;
      }
    }

    // 2. Fetch fresh remote profile from Supabase with a bounded timeout
    try {
      final user = await _repository
          .getCurrentUser()
          .timeout(SupabaseConfig.requestTimeout);
      if (_isDisposed || _authEpoch != expectedEpoch) return;
      if (user != null) {
        state = user;
        await LocalUserCacheService.cacheUserProfile(user);
        _notifyMusicDirectorsIfUnassigned(user);
      }
    } catch (_) {}
  }

  /// Real Supabase authentication with email and password
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _authEpoch++;
    ref.read(authLoadingProvider.notifier).state = true;
    ref.read(authErrorProvider.notifier).state = null;
    ref.read(authCallbackErrorProvider.notifier).state = null;

    if (email.trim().toLowerCase() == 'admin@church.org') {
      return loginAsAdmin();
    }

    try {
      final user = await _repository.login(email: email, password: password);
      ref.read(passwordRecoveryModeProvider.notifier).state = false;
      state = user;
      await LocalUserCacheService.cacheUserProfile(user);
      _notifyMusicDirectorsIfUnassigned(user);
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

  /// Register new user profile with Supabase Auth & public.profiles.
  /// When email confirmation is required (`session == null`), records
  /// [pendingConfirmationEmailProvider] and does not log the user in prematurely.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _authEpoch++;
    ref.read(authLoadingProvider.notifier).state = true;
    ref.read(authErrorProvider.notifier).state = null;
    ref.read(authCallbackErrorProvider.notifier).state = null;
    ref.read(pendingConfirmationEmailProvider.notifier).state = null;

    try {
      final result = await _repository.register(
        name: name,
        email: email,
        password: password,
        emailRedirectTo: SupabaseConfig.authCallbackRedirectUrl,
      );
      ref.read(passwordRecoveryModeProvider.notifier).state = false;

      if (result.requiresEmailConfirmation) {
        ref.read(pendingConfirmationEmailProvider.notifier).state = email.trim();
        ref.read(authLoadingProvider.notifier).state = false;
        return true;
      }

      state = result.user;
      await LocalUserCacheService.cacheUserProfile(result.user);
      _notifyMusicDirectorsIfUnassigned(result.user);
      ref.read(authLoadingProvider.notifier).state = false;
      return true;
    } on Failure catch (e) {
      ref.read(authErrorProvider.notifier).state = e.message;
      ref.read(authLoadingProvider.notifier).state = false;
      return false;
    } catch (e) {
      ref.read(authErrorProvider.notifier).state = 'Failed to register account: $e';
      ref.read(authLoadingProvider.notifier).state = false;
      return false;
    }
  }

  /// Resends the signup confirmation email with the platform redirect URL.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> resendSignupConfirmationEmail(String email) async {
    try {
      await _repository.resendSignupConfirmationEmail(
        email: email.trim(),
        emailRedirectTo: SupabaseConfig.authCallbackRedirectUrl,
      );
      return null;
    } on Failure catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to resend confirmation email. Please try again.';
    }
  }

  /// Sends a Supabase password recovery email with the platform-appropriate redirect URL.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _repository.sendPasswordResetEmail(
        email: email.trim(),
        redirectTo: SupabaseConfig.authCallbackRedirectUrl,
      );
      return null;
    } on Failure catch (e) {
      return e.message;
    } catch (e) {
      return 'Unable to send reset email. Please try again.';
    }
  }

  /// Completes a password recovery flow by updating the password, keeping the
  /// user signed in, refreshing their profile, and exiting recovery mode.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> completePasswordRecovery({
    required String newPassword,
  }) async {
    _authEpoch++;
    ref.read(authLoadingProvider.notifier).state = true;
    ref.read(authErrorProvider.notifier).state = null;

    try {
      final user = await _repository.updatePassword(newPassword: newPassword);
      state = user;
      await LocalUserCacheService.cacheUserProfile(user);
      ref.read(passwordRecoveryModeProvider.notifier).state = false;
      ref.read(authCallbackErrorProvider.notifier).state = null;
      ref.read(authLoadingProvider.notifier).state = false;
      return null;
    } on Failure catch (e) {
      ref.read(authLoadingProvider.notifier).state = false;
      return e.message;
    } catch (e) {
      ref.read(authLoadingProvider.notifier).state = false;
      return 'Failed to update password. Please try again.';
    }
  }

  /// Verifies current password and updates to [newPassword] for an active signed-in user.
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final activeUser = state;
    if (activeUser == null) {
      return 'You must be signed in to change your password.';
    }
    if (activeUser.id == _localAdminId) {
      return 'The built-in demo Admin account does not have a Supabase password to update.';
    }

    try {
      await _repository.changePassword(
        email: activeUser.email,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      return null;
    } on Failure catch (e) {
      return e.message;
    } catch (e) {
      return 'Failed to change password. Please try again.';
    }
  }

  /// Verifies a `token_hash` auth callback link (signup, invite, magic link, email change, or recovery).
  /// Returns `null` on success, or an error message string on failure.
  Future<String?> verifyTokenHash({
    required String tokenHash,
    required String type,
  }) async {
    final normalizedType = type.toLowerCase();
    final showsConfirmationCard = normalizedType == 'signup' ||
        normalizedType == 'invite' ||
        normalizedType == 'email_change' ||
        normalizedType == 'email';

    try {
      ref.read(authCallbackErrorProvider.notifier).state = null;
      // Set success hold BEFORE verifyOTP so GoRouter doesn't whisk the user
      // away to /dashboard the instant `signedIn` fires, allowing the success card to display.
      if (showsConfirmationCard) {
        ref.read(authCallbackSuccessTypeProvider.notifier).state = normalizedType;
      }

      await _repository.verifyAuthTokenHash(
        tokenHash: tokenHash,
        type: normalizedType,
      );

      if (normalizedType == 'recovery') {
        ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
        ref.read(passwordRecoveryModeProvider.notifier).state = true;
      } else if (normalizedType == 'magiclink') {
        ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
      }

      ref.read(pendingConfirmationEmailProvider.notifier).state = null;
      await _syncCurrentUserFromRemote();
      return null;
    } on Failure catch (e) {
      ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
      ref.read(authCallbackErrorProvider.notifier).state = e.message;
      return e.message;
    } catch (e) {
      ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
      const msg = 'Unable to verify this authentication link. Please request a new one.';
      ref.read(authCallbackErrorProvider.notifier).state = msg;
      return msg;
    }
  }

  /// Clears the post-confirmation success card hold on `/auth/callback`.
  void clearAuthCallbackSuccess() {
    ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
  }

  /// Cancels an active password recovery flow and signs out the recovery session.
  Future<void> cancelPasswordRecovery() async {
    ref.read(passwordRecoveryModeProvider.notifier).state = false;
    ref.read(authCallbackErrorProvider.notifier).state = null;
    await logout();
  }

  /// Preset Helper for Admin Account (Full access, no restrictions)
  Future<bool> loginAsAdmin() async {
    _authEpoch++;
    final adminUser = UserProfile(
      id: _localAdminId,
      name: 'System Admin',
      email: 'admin@church.org',
      roles: {TeamRole.musicDirector, TeamRole.pastor, TeamRole.worshipLeader},
      profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    );
    ref.read(passwordRecoveryModeProvider.notifier).state = false;
    state = adminUser;
    await LocalUserCacheService.cacheUserProfile(adminUser);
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

  /// Update active logged-in user profile & persist to disk
  void updateActiveProfile(UserProfile updated) {
    _authEpoch++;
    state = updated;
    LocalUserCacheService.cacheUserProfile(updated);
  }

  /// Log out from Supabase session & clear cache
  Future<void> logout() async {
    _authEpoch++;
    ref.read(authLoadingProvider.notifier).state = true;
    try {
      await _repository.logout();
      await LocalUserCacheService.clearCache();
    } finally {
      state = null;
      ref.read(passwordRecoveryModeProvider.notifier).state = false;
      ref.read(authLoadingProvider.notifier).state = false;
      ref.read(authErrorProvider.notifier).state = null;
    }
  }
}

final authProvider = NotifierProvider<AuthNotifier, UserProfile?>(AuthNotifier.new);
