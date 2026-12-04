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
/// Displays a loading state while PKCE / implicit / `token_hash` verification
/// finishes, and presents a clean recovery UI if the email link expired or failed.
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
  bool _didProcessTokenHash = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _processCallbackIfNeeded();
    });

    _timeoutTimer = Timer(const Duration(seconds: 6), () {
      if (!mounted) return;
      final user = ref.read(authProvider);
      final isRecovery = ref.read(passwordRecoveryModeProvider);
      final existingError = ref.read(authCallbackErrorProvider);
      if (user == null && !isRecovery && existingError == null) {
        setState(() {
          _hasTimedOut = true;
        });
      }
    });
  }

  Future<void> _processCallbackIfNeeded() async {
    if (!mounted || _didProcessTokenHash) return;

    final routeInfo = AuthCallbackInfo.fromUri(widget.uri);
    final initialInfo = ref.read(initialAuthCallbackInfoProvider);

    final routeError = routeInfo.errorMessage;
    if (routeError != null && routeError.isNotEmpty) {
      ref.read(authCallbackErrorProvider.notifier).state = routeError;
      return;
    }

    final tokenHash = routeInfo.hasTokenHash
        ? routeInfo.tokenHash!
        : (initialInfo.hasTokenHash ? initialInfo.tokenHash! : null);
    final otpType = routeInfo.hasTokenHash
        ? routeInfo.otpType!
        : (initialInfo.hasTokenHash ? initialInfo.otpType! : null);

    if (tokenHash != null && otpType != null) {
      _didProcessTokenHash = true;
      await ref.read(authProvider.notifier).verifyTokenHash(
            tokenHash: tokenHash,
            type: otpType,
          );
    }
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _goToLogin() {
    ref.read(authCallbackErrorProvider.notifier).state = null;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final callbackError = ref.watch(authCallbackErrorProvider);
    final effectiveError = callbackError ??
        (_hasTimedOut
            ? 'This link has expired, was already used, or was opened in a different browser. Please request a new email link.'
            : null);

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
                        child: effectiveError == null
                            ? _buildVerifyingState(isDark)
                            : _buildErrorState(isDark, effectiveError),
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
}
