import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/theme/app_theme.dart';
import '../domain/providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isResending = false;
  int _resendCooldownSeconds = 0;
  String? _resendError;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startResendCooldown() {
    _cooldownTimer?.cancel();
    setState(() {
      _resendCooldownSeconds = 60;
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldownSeconds <= 1) {
        timer.cancel();
        setState(() {
          _resendCooldownSeconds = 0;
        });
      } else {
        setState(() {
          _resendCooldownSeconds--;
        });
      }
    });
  }

  Future<void> _handleResendConfirmation(String email) async {
    if (_isResending || _resendCooldownSeconds > 0) return;

    setState(() {
      _isResending = true;
      _resendError = null;
    });

    final error = await ref
        .read(authProvider.notifier)
        .resendSignupConfirmationEmail(email);

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _isResending = false;
        _resendError = error;
      });
      return;
    }

    setState(() {
      _isResending = false;
    });
    _startResendCooldown();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Confirmation link resent to $email. Please check your inbox.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final fullName = '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}'.trim();

    final ok = await ref.read(authProvider.notifier).register(
          name: fullName,
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );

    if (!mounted || !ok) return;

    if (ref.read(pendingConfirmationEmailProvider) != null) {
      _startResendCooldown();
      return;
    }

    if (ref.read(authProvider) != null) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLoading = ref.watch(authLoadingProvider);
    final errorMessage = ref.watch(authErrorProvider);
    final pendingEmail = ref.watch(pendingConfirmationEmailProvider);
    final responsive = context.responsive;
    final isElevatedCard = responsive.isTabletOrLarger;
    final isCompact = responsive.isCompactPhone;

    Widget buildFirstNameField() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('First Name', isDark),
          const SizedBox(height: 6),
          TextFormField(
            controller: _firstNameController,
            textCapitalization: TextCapitalization.words,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: isDark ? AppTheme.textLight : AppTheme.textDark,
            ),
            decoration: _inputDecoration(
              hint: 'e.g. Alex',
              icon: Icons.person_outline,
              isDark: isDark,
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
        ],
      );
    }

    Widget buildLastNameField() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLabel('Last Name', isDark),
          const SizedBox(height: 6),
          TextFormField(
            controller: _lastNameController,
            textCapitalization: TextCapitalization.words,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: isDark ? AppTheme.textLight : AppTheme.textDark,
            ),
            decoration: _inputDecoration(
              hint: 'e.g. Morgan',
              icon: Icons.person_outline,
              isDark: isDark,
            ),
            validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
          ),
        ],
      );
    }

    final formContent = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Image.asset(
            AppAssets.logoTextNoBox,
            height: responsive.isShortLandscape ? 56 : 72,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Create Account',
          textAlign: isElevatedCard ? TextAlign.center : TextAlign.start,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Register your profile to access church song library and worship setlists',
          textAlign: isElevatedCard ? TextAlign.center : TextAlign.start,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.secondaryTextColor(context),
          ),
        ),
        const SizedBox(height: 24),

        if (errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              errorMessage,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: const Color(0xFFEF4444),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],

        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // First Name & Last Name (stack on compact phones < 380dp)
              if (isCompact) ...[
                buildFirstNameField(),
                const SizedBox(height: 14),
                buildLastNameField(),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: buildFirstNameField()),
                    const SizedBox(width: 12),
                    Expanded(child: buildLastNameField()),
                  ],
                ),
              const SizedBox(height: 16),

                        // Email
                        _buildLabel('Email Address', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                          decoration: _inputDecoration(hint: 'alex@church.org', icon: Icons.mail_outline_rounded, isDark: isDark),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Email is required';
                            if (!v.contains('@')) return 'Enter a valid email';
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Password
                        _buildLabel('Password', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                          decoration: _inputDecoration(
                            hint: '••••••••',
                            icon: Icons.lock_outline_rounded,
                            isDark: isDark,
                            suffixIcon: IconButton(
                              icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                          ),
                          validator: (v) => v == null || v.length < 6 ? 'Password must be at least 6 characters' : null,
                        ),
                        const SizedBox(height: 16),

                        // Confirm Password
                        _buildLabel('Confirm Password', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirmPassword,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                          decoration: _inputDecoration(
                            hint: '••••••••',
                            icon: Icons.lock_clock_outlined,
                            isDark: isDark,
                            suffixIcon: IconButton(
                              icon: Icon(_obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                              onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                            ),
                          ),
                          validator: (v) {
                            if (v != _passwordController.text) return 'Passwords do not match';
                            return null;
                          },
                        ),
                        const SizedBox(height: 28),

                        // Register Button
                        SizedBox(
                          height: 52,
                          child: ElevatedButton(
                            onPressed: isLoading ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                                  )
                                : Text(
                                    'Complete Registration',
                                    style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
            ],
          ),
        ),
      ],
    );

    final activeContent = pendingEmail != null
        ? _buildCheckEmailContent(
            pendingEmail: pendingEmail,
            isDark: isDark,
            isShortLandscape: responsive.isShortLandscape,
          )
        : formContent;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B1326) : AppTheme.backgroundColorLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: isDark ? AppTheme.textLight : AppTheme.textDark),
          onPressed: () {
            ref.read(pendingConfirmationEmailProvider.notifier).state = null;
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/login');
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 16.0 : 24.0,
              vertical: 16.0,
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: isElevatedCard ? 500 : ResponsiveBreakpoints.maxFormWidth,
              ),
              child: isElevatedCard
                  ? Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF171F33).withValues(alpha: 0.9)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.borderColor(context)),
                        boxShadow: [
                          BoxShadow(
                            color: isDark
                                ? Colors.black.withValues(alpha: 0.35)
                                : const Color(0xFF0F172A).withValues(alpha: 0.08),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: activeContent,
                    )
                  : activeContent,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCheckEmailContent({
    required String pendingEmail,
    required bool isDark,
    required bool isShortLandscape,
  }) {
    final canResend = !_isResending && _resendCooldownSeconds == 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Image.asset(
            AppAssets.logoTextNoBox,
            height: isShortLandscape ? 56 : 72,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 20),
        Center(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.mark_email_unread_outlined,
              color: AppTheme.primaryColor,
              size: 36,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Check Your Email',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'We sent a confirmation link to $pendingEmail. Open your inbox (and spam folder) and tap the link to activate your Bansay account.',
          textAlign: TextAlign.center,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            color: AppTheme.textSlate,
            height: 1.5,
          ),
        ),
        if (_resendError != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFEF4444).withValues(alpha: 0.4),
              ),
            ),
            child: Text(
              _resendError!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFDC2626),
              ),
            ),
          ),
        ],
        const SizedBox(height: 24),
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: () {
              ref.read(pendingConfirmationEmailProvider.notifier).state = null;
              context.go('/login');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Go to Sign In',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 48,
          child: OutlinedButton(
            onPressed: canResend ? () => _handleResendConfirmation(pendingEmail) : null,
            style: OutlinedButton.styleFrom(
              foregroundColor: isDark ? AppTheme.textLight : AppTheme.textDark,
              side: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _isResending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _resendCooldownSeconds > 0
                        ? 'Resend Confirmation Email (${_resendCooldownSeconds}s)'
                        : 'Resend Confirmation Email',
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

  Widget _buildLabel(String text, bool isDark) {
    return Text(
      text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    required bool isDark,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.normal,
        color: isDark
            ? const Color(0xFF94A3B8).withValues(alpha: 0.38)
            : const Color(0xFF64748B).withValues(alpha: 0.45),
      ),
      filled: true,
      fillColor: isDark ? const Color(0xFF0F172A).withValues(alpha: 0.6) : const Color(0xFFF8FAFC),
      prefixIcon: Icon(icon, color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B), size: 20),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.8)),
    );
  }
}
