import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/entities/auth_callback_info.dart';
import '../domain/providers/auth_provider.dart';
import 'widgets/forgot_password_dialog.dart';

/// Landing screen for Supabase authentication callbacks (`/auth/callback`).
///
/// For `token_hash` links (`signup`, `invite`, `magiclink`, `email_change`,
/// `recovery`), presents a scanner-proof 1-tap confirmation button before
/// invoking `verifyOTP()`, then displays a clean confirmation success card
/// (or navigates directly for magic link / password recovery).
class AuthCallbackScreen extends ConsumerStatefulWidget {
  final Uri uri;

  const AuthCallbackScreen({
    super.key,
    required this.uri,
  });

  @override
  ConsumerState<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends ConsumerState<AuthCallbackScreen> {
  Timer? _timeoutTimer;
  bool _hasTimedOut = false;
  bool _isVerifyingTokenHash = false;
  String? _pendingTokenHash;
  String? _pendingOtpType;

  @override
  void initState() {
    super.initState();
    final routeInfo = AuthCallbackInfo.fromUri(widget.uri);
    final initialInfo = ref.read(initialAuthCallbackInfoProvider);

    if (routeInfo.hasTokenHash) {
      _pendingTokenHash = routeInfo.tokenHash;
      _pendingOtpType = routeInfo.otpType;
    } else if (initialInfo.hasTokenHash) {
      _pendingTokenHash = initialInfo.tokenHash;
      _pendingOtpType = initialInfo.otpType;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final routeError = routeInfo.errorMessage;
      if (routeError != null && routeError.isNotEmpty) {
        ref.read(authCallbackErrorProvider.notifier).state = routeError;
      }
    });

    // Only time out legacy auto-exchanging links (PKCE/implicit without token_hash).
    // Token-hash links wait indefinitely for the user's explicit 1-tap confirmation.
    if (_pendingTokenHash == null) {
      _timeoutTimer = Timer(const Duration(seconds: 6), () {
        if (!mounted) return;
        final user = ref.read(authProvider);
        final isRecovery = ref.read(passwordRecoveryModeProvider);
        final existingError = ref.read(authCallbackErrorProvider);
        final successType = ref.read(authCallbackSuccessTypeProvider);
        if (user == null &&
            !isRecovery &&
            existingError == null &&
            successType == null) {
          setState(() {
            _hasTimedOut = true;
          });
        }
      });
    }
  }

  Future<void> _handleConfirmTokenHash() async {
    final tokenHash = _pendingTokenHash;
    final otpType = _pendingOtpType;
    if (tokenHash == null || otpType == null || _isVerifyingTokenHash) return;

    setState(() {
      _isVerifyingTokenHash = true;
    });

    final error = await ref.read(authProvider.notifier).verifyTokenHash(
          tokenHash: tokenHash,
          type: otpType,
        );

    if (!mounted) return;

    setState(() {
      _isVerifyingTokenHash = false;
      if (error == null) {
        _pendingTokenHash = null;
      }
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _goToLogin() {
    ref.read(authCallbackErrorProvider.notifier).state = null;
    ref.read(authCallbackSuccessTypeProvider.notifier).state = null;
    context.go('/login');
  }

  void _continueAfterSuccess() {
    ref.read(authProvider.notifier).clearAuthCallbackSuccess();
    final user = ref.read(authProvider);
    context.go(user != null ? '/dashboard' : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final callbackError = ref.watch(authCallbackErrorProvider);
    final successType = ref.watch(authCallbackSuccessTypeProvider);
    final effectiveError = callbackError ??
        (_hasTimedOut
            ? 'This link has expired, was already used, or was opened in a different browser. Please request a new email link.'
            : null);

    Widget cardBody;
    if (effectiveError != null) {
      cardBody = _buildErrorState(isDark, effectiveError);
    } else if (successType != null && !_isVerifyingTokenHash) {
      cardBody = _buildSuccessState(isDark, successType);
    } else if (_pendingTokenHash != null && _pendingOtpType != null) {
      cardBody = _buildConfirmActionState(isDark, _pendingOtpType!);
    } else {
      cardBody = _buildVerifyingState(isDark);
    }

    final responsive = context.responsive;
    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0B1326) : AppTheme.backgroundColorLight,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: responsive.isCompactPhone ? 16 : 24,
              vertical: 24,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: ResponsiveBreakpoints.maxFormWidth,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    AppAssets.logoTextNoBox,
                    height: responsive.isShortLandscape ? 68 : 92,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 28),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                      child: Container(
                        padding: EdgeInsets.all(
                          responsive.isCompactPhone ? 20 : 28,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF171F33).withValues(alpha: 0.85)
                              : Colors.white.withValues(alpha: 0.95),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF334155).withValues(alpha: 0.6)
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        child: cardBody,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmActionState(bool isDark, String otpType) {
    final copy = _copyForOtpType(otpType);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(
              copy.icon,
              color: AppTheme.primaryColor,
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          copy.title,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          copy.subtitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: _isVerifyingTokenHash ? null : _handleConfirmTokenHash,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isVerifyingTokenHash
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Text(
                    copy.buttonLabel,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        TextButton(
          onPressed: _isVerifyingTokenHash ? null : _goToLogin,
          child: Text(
            'Back to Sign In',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSlate,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessState(bool isDark, String successType) {
    final String title;
    final String subtitle;
    switch (successType) {
      case 'invite':
        title = 'Invitation Accepted!';
        subtitle =
            'Your Bansay account is ready. Continue here or open the Bansay mobile app to sign in.';
      case 'email_change':
        title = 'Email Address Updated!';
        subtitle =
            'Your new email address has been verified and saved to your Bansay account.';
      default:
        title = 'Email Confirmed!';
        subtitle =
            'Your Bansay account is now active. You can continue right here or return to the Bansay mobile app to sign in.';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF10B981),
              size: 34,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          title,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: _continueAfterSuccess,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Continue to Bansay',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildVerifyingState(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: AppTheme.primaryColor,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Verifying your link...',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Please wait a moment while we securely verify your email link.',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(bool isDark, String errorMessage) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.link_off_rounded,
              color: Color(0xFFEF4444),
              size: 32,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Link Expired or Invalid',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          errorMessage,
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: () => showForgotPasswordDialog(context, ref),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Request New Reset Link',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: OutlinedButton(
            onPressed: _goToLogin,
            style: OutlinedButton.styleFrom(
              foregroundColor: isDark ? AppTheme.textLight : AppTheme.textDark,
              side: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFCBD5E1),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Back to Sign In',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  _ConfirmCopy _copyForOtpType(String otpType) {
    switch (otpType.toLowerCase()) {
      case 'recovery':
        return const _ConfirmCopy(
          icon: Icons.lock_reset_rounded,
          title: 'Reset Your Password',
          subtitle:
              'Tap the button below to verify your reset link and choose a new password for your Bansay account.',
          buttonLabel: 'Continue to Reset Password',
        );
      case 'magiclink':
        return const _ConfirmCopy(
          icon: Icons.login_rounded,
          title: 'Sign In to Bansay',
          subtitle:
              'Tap the button below to verify your one-time magic link and sign in to your account.',
          buttonLabel: 'Sign In to Bansay',
        );
      case 'invite':
        return const _ConfirmCopy(
          icon: Icons.group_add_outlined,
          title: 'Accept Your Invitation',
          subtitle:
              'Tap the button below to accept your worship team invitation and activate your Bansay account.',
          buttonLabel: 'Accept Invitation',
        );
      case 'email_change':
        return const _ConfirmCopy(
          icon: Icons.alternate_email_rounded,
          title: 'Confirm New Email',
          subtitle:
              'Tap the button below to confirm and apply your new email address on Bansay.',
          buttonLabel: 'Confirm New Email',
        );
      case 'signup':
      default:
        return const _ConfirmCopy(
          icon: Icons.mark_email_read_outlined,
          title: 'Confirm Your Email',
          subtitle:
              'Tap the button below to verify your email address and activate your Bansay account.',
          buttonLabel: 'Confirm Email Address',
        );
    }
  }
}

class _ConfirmCopy {
  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;

  const _ConfirmCopy({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
  });
}
