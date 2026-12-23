import 'package:flutter/foundation.dart';

class SupabaseConfig {
  SupabaseConfig._();

  static const Duration requestTimeout = Duration(seconds: 5);
  static const Duration writeTimeout = Duration(seconds: 15);

  static const String url = 'https://mbnmbcsehdsmcipiywip.supabase.co';
  static const String publishableKey = 'sb_publishable_2JRKBp63BIzzcdYC5wEV7w__GN696r1';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1ibm1iY3NlaGRzbWNpcGl5d2lwIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODc0NTk1NzcsImV4cCI6MjEwMzAzNTU3N30.pfskwySBuGwJxsyaM0hr7IVfHX-1EaShnJ3JLOE2mkI';

  /// Production deployed web app origin (Vercel).
  static const String webAppOrigin = 'https://music-team-management.vercel.app';

  /// Registered native deep link for Android & iOS auth callbacks.
  static const String mobileAuthCallbackUrl = 'bansay://app/auth/callback';

  /// Resolves the appropriate Supabase auth callback redirect URL for the
  /// current platform. On Web, prefers the active `Uri.base.origin` so
  /// production, preview, and localhost environments all redirect cleanly.
  static String get authCallbackRedirectUrl {
    if (kIsWeb) {
      final origin = _safeWebOrigin();
      return '$origin/auth/callback';
    }
    return mobileAuthCallbackUrl;
  }

  static String _safeWebOrigin() {
    try {
      final base = Uri.base;
      if ((base.scheme == 'http' || base.scheme == 'https') && base.host.isNotEmpty) {
        return base.origin;
      }
    } catch (_) {}
    return webAppOrigin;
  }
}
