/// Captures Supabase authentication callback metadata from an incoming URL
/// (query string and/or hash fragment) before `Supabase.initialize()` clears
/// URL parameters on Web.
class AuthCallbackInfo {
  final bool isRecoveryHint;
  final bool hasAuthPayload;
  final String? errorMessage;
  final String? tokenHash;
  final String? otpType;

  const AuthCallbackInfo({
    this.isRecoveryHint = false,
    this.hasAuthPayload = false,
    this.errorMessage,
    this.tokenHash,
    this.otpType,
  });

  const AuthCallbackInfo.none()
      : isRecoveryHint = false,
        hasAuthPayload = false,
        errorMessage = null,
        tokenHash = null,
        otpType = null;

  bool get hasTokenHash =>
      tokenHash != null && tokenHash!.isNotEmpty && otpType != null && otpType!.isNotEmpty;

  factory AuthCallbackInfo.fromUri(Uri uri) {
    final params = <String, String>{...uri.queryParameters};

    if (uri.fragment.isNotEmpty) {
      // Handle both `#access_token=...&type=recovery` and `#/auth/callback?error=...`
      final fragment = uri.fragment;
      final queryStart = fragment.indexOf('?');
      final fragmentQuery = queryStart >= 0 ? fragment.substring(queryStart + 1) : fragment;
      if (fragmentQuery.contains('=')) {
        try {
          params.addAll(Uri.splitQueryString(fragmentQuery));
        } catch (_) {
          // Ignore non-query fragments such as plain route hashes.
        }
      }
    }

    final type = (params['type'] ?? params['flow'] ?? '').toLowerCase();
    final error = params['error'];
    final errorCode = params['error_code'];
    final errorDescription = params['error_description'];
    final tokenHash = params['token_hash'];
    final hasCode = params.containsKey('code');
    final hasAccessToken = params.containsKey('access_token');
    final hasError = (error != null && error.isNotEmpty) ||
        (errorCode != null && errorCode.isNotEmpty) ||
        (errorDescription != null && errorDescription.isNotEmpty);

    final normalizedPath = uri.path.toLowerCase();
    final isRecoveryHint = type == 'recovery' || normalizedPath == '/reset-password';

    final friendlyError = hasError
        ? formatAuthCallbackError(
            error: error,
            errorCode: errorCode,
            errorDescription: errorDescription,
          )
        : null;

    return AuthCallbackInfo(
      isRecoveryHint: isRecoveryHint,
      hasAuthPayload: hasCode || hasAccessToken || hasError || (tokenHash != null && tokenHash.isNotEmpty),
      errorMessage: friendlyError,
      tokenHash: tokenHash,
      otpType: type.isNotEmpty ? type : null,
    );
  }

  /// Maps raw Supabase callback error parameters into clear user-facing copy.
  static String formatAuthCallbackError({
    String? error,
    String? errorCode,
    String? errorDescription,
  }) {
    final combined = '${errorCode ?? ''} ${error ?? ''} ${errorDescription ?? ''}'.toLowerCase();
    if (combined.contains('otp_expired') || combined.contains('expired')) {
      return 'This link has expired or has already been used. Please request a new email link.';
    }
    if (combined.contains('code verifier') || combined.contains('pkce')) {
      return 'This reset link must be opened in the same browser or app where it was requested. Please request a new reset link here.';
    }
    if (errorDescription != null && errorDescription.trim().isNotEmpty) {
      return errorDescription.replaceAll('+', ' ').trim();
    }
    if (combined.contains('access_denied')) {
      return 'Access denied: this link is invalid or has already been used. Please request a new link.';
    }
    return 'Unable to verify this authentication link. Please request a new one.';
  }
}
