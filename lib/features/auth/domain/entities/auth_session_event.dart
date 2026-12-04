enum AuthSessionEventType {
  passwordRecovery,
  signedIn,
  signedOut,
  userUpdated,
  authError,
}

/// Domain-level auth lifecycle event decoupled from `supabase_flutter`.
class AuthSessionEvent {
  final AuthSessionEventType type;
  final String? message;

  const AuthSessionEvent({
    required this.type,
    this.message,
  });

  const AuthSessionEvent.passwordRecovery()
      : type = AuthSessionEventType.passwordRecovery,
        message = null;

  const AuthSessionEvent.signedIn()
      : type = AuthSessionEventType.signedIn,
        message = null;

  const AuthSessionEvent.signedOut()
      : type = AuthSessionEventType.signedOut,
        message = null;

  const AuthSessionEvent.userUpdated()
      : type = AuthSessionEventType.userUpdated,
        message = null;

  const AuthSessionEvent.authError(String this.message)
      : type = AuthSessionEventType.authError;
}
