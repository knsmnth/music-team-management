import '../../../profile/domain/entities/user_profile.dart';

/// Result of a sign-up request indicating whether the user is signed in
/// immediately or must confirm their email address first.
class AuthRegistrationResult {
  final UserProfile user;
  final bool requiresEmailConfirmation;

  const AuthRegistrationResult({
    required this.user,
    this.requiresEmailConfirmation = false,
  });
}
