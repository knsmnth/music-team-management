import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/theme/app_theme.dart';

class LandingScreen extends ConsumerWidget {
  const LandingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final responsive = context.responsive;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0B1326) : AppTheme.backgroundColorLight,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isSplitHero = constraints.maxWidth >= ResponsiveBreakpoints.splitMedium;
            final isCompact = responsive.isCompactPhone;
            final horizontalPadding = isCompact
                ? 16.0
                : (isSplitHero ? 40.0 : (responsive.isTablet ? 32.0 : 24.0));
            final verticalPadding = responsive.isShortLandscape ? 16.0 : 32.0;

            final heroColumn = _buildHeroSection(
              context,
              isDark: isDark,
              isSplitHero: isSplitHero,
              isCompact: isCompact,
            );

            final featuresColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildFeatureCard(
                  context,
                  isDark: isDark,
                  icon: Icons.my_library_music_rounded,
                  color: const Color(0xFF3B82F6),
                  title: 'Song Library & Lyrics',
                  description: 'Search chords, YouTube links, and key transposed song sheets.',
                ),
                const SizedBox(height: 14),
                _buildFeatureCard(
                  context,
                  isDark: isDark,
                  icon: Icons.calendar_month_rounded,
                  color: const Color(0xFF10B981),
                  title: 'Service Scheduling',
                  description: 'Track member availability, service dates, and setlist deadlines.',
                ),
                const SizedBox(height: 14),
                _buildFeatureCard(
                  context,
                  isDark: isDark,
                  icon: Icons.groups_rounded,
                  color: const Color(0xFF8B5CF6),
                  title: 'Role Assignments',
                  description: 'Assign Emcees, Vocalists, Band Members, Media, and Departmental Offertory.',
                ),
              ],
            );

            final actionButtons = _buildActionButtons(
              context,
              isDark: isDark,
              isSplitHero: isSplitHero,
            );

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: verticalPadding,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - verticalPadding * 2),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isSplitHero ? 1080 : 560,
                    ),
                    child: isSplitHero
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                flex: 11,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    heroColumn,
                                    const SizedBox(height: 32),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: 420),
                                      child: actionButtons,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 48),
                              Expanded(
                                flex: 10,
                                child: featuresColumn,
                              ),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!responsive.isShortLandscape) const SizedBox(height: 12),
                              heroColumn,
                              SizedBox(height: isCompact ? 24 : 32),
                              featuresColumn,
                              SizedBox(height: isCompact ? 28 : 36),
                              actionButtons,
                            ],
                          ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroSection(
    BuildContext context, {
    required bool isDark,
    required bool isSplitHero,
    required bool isCompact,
  }) {
    final textAlign = isSplitHero ? TextAlign.start : TextAlign.center;
    final crossAlign =
        isSplitHero ? CrossAxisAlignment.start : CrossAxisAlignment.center;

    return Column(
      crossAxisAlignment: crossAlign,
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          AppAssets.logoTextNoBox,
          height: isSplitHero ? 132 : (isCompact ? 96 : 120),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
        SizedBox(height: isCompact ? 14 : 20),
        Text(
          'Music Team Management',
          textAlign: textAlign,
          style: GoogleFonts.plusJakartaSans(
            fontSize: isSplitHero ? 32 : (isCompact ? 20 : 22),
            fontWeight: FontWeight.bold,
            letterSpacing: -0.5,
            height: 1.2,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Streamlining Church Worship Services, Setlists, Roster Assignments & Song Libraries',
          textAlign: textAlign,
          style: GoogleFonts.plusJakartaSans(
            fontSize: isSplitHero ? 16 : 14,
            color: AppTheme.secondaryTextColor(context),
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(
    BuildContext context, {
    required bool isDark,
    required bool isSplitHero,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: () => context.push('/register'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              'Create New Account',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: OutlinedButton(
            onPressed: () => context.push('/login'),
            style: OutlinedButton.styleFrom(
              foregroundColor: isDark ? AppTheme.textLight : AppTheme.textDark,
              side: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1),
                width: 1.5,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'I already have an account (Sign In)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCard(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required Color color,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.textSlate,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
