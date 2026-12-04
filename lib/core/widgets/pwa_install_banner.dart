import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../responsive/responsive_breakpoints.dart';
import '../responsive/responsive_layout.dart';
import '../theme/app_theme.dart';
import '../utils/pwa_install_helper.dart';

/// Dismissible banner shown in iOS Safari when the web app is not yet installed
/// to the iPhone/iPad Home Screen as a standalone PWA.
class PwaInstallBanner extends StatefulWidget {
  const PwaInstallBanner({super.key});

  @override
  State<PwaInstallBanner> createState() => _PwaInstallBannerState();
}

class _PwaInstallBannerState extends State<PwaInstallBanner> {
  static const String _dismissedKey = 'bansay_ios_pwa_banner_dismissed_v1';
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _checkVisibility();
  }

  Future<void> _checkVisibility() async {
    if (!PwaInstallHelper.shouldSuggestIosInstall) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissed = prefs.getBool(_dismissedKey) ?? false;
      if (!dismissed && mounted) {
        setState(() => _visible = true);
      }
    } catch (_) {}
  }

  Future<void> _dismiss() async {
    setState(() => _visible = false);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_dismissedKey, true);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTabletOrLarger = context.isTabletOrLarger;
    return Material(
      color: isDark ? const Color(0xFF141C2F) : const Color(0xFFEFF6FF),
      child: SafeArea(
        bottom: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: AppTheme.primaryColor.withValues(alpha: 0.2),
              ),
            ),
          ),
          child: ResponsiveCenter(
            maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.ios_share_rounded,
                    size: 18,
                    color: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isTabletOrLarger
                        ? 'Install Bansay on iPad: tap Share in Safari, then "Add to Home Screen".'
                        : 'Install Bansay on iPhone: tap Share in Safari, then "Add to Home Screen".',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Dismiss',
                  onPressed: _dismiss,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
