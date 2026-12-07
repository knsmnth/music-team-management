import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/services/realtime_sync_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/user_avatar_view.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../notifications/domain/providers/notification_providers.dart';
import '../../notifications/presentation/widgets/notification_center_modal.dart';
import '../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../service_calendar/domain/entities/event.dart';
import '../../setlists/data/repositories/setlist_repository_impl.dart';
import '../../setlists/domain/entities/setlist.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final hasRole = user?.hasAssignedRole ?? false;
    final showDesktopHeader = context.isDesktopOrLaptop;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final gutter = ResponsiveBreakpoints.gutterForWidth(width);
            final isSplit = width >= ResponsiveBreakpoints.splitWide;
            final useSetlistGrid = width >= 620;
            final setlistGridColumns = isSplit
                ? 2
                : (width >= 960 ? 3 : 2);

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 28),
              child: ResponsiveCenter(
                maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DashboardBrandHeader(isDesktopSidebarMode: showDesktopHeader),
                    const SizedBox(height: 8),
                    if (!isSplit) ...[
                      const _DashboardHeader(),
                      if (!hasRole) ...[
                        const SizedBox(height: 12),
                        const _UnassignedRoleBanner(),
                      ],
                      const SizedBox(height: 20),
                      const _QuickActions(),
                      const SizedBox(height: 24),
                      _RecentSongLists(
                        useGrid: useSetlistGrid,
                        gridColumns: setlistGridColumns,
                      ),
                      const SizedBox(height: 24),
                      const _UpcomingServices(),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 7,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const _DashboardHeader(),
                                if (!hasRole) ...[
                                  const SizedBox(height: 12),
                                  const _UnassignedRoleBanner(),
                                ],
                                const SizedBox(height: 20),
                                const _QuickActions(),
                                const SizedBox(height: 24),
                                _RecentSongLists(
                                  useGrid: true,
                                  gridColumns: setlistGridColumns,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 24),
                          const Expanded(
                            flex: 5,
                            child: _UpcomingServices(),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Top Brand Header with small transparent logo on the left and Notification Bell on the right
class _DashboardBrandHeader extends ConsumerWidget {
  final bool isDesktopSidebarMode;

  const _DashboardBrandHeader({this.isDesktopSidebarMode = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (isDesktopSidebarMode)
            Text(
              'Dashboard',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppTheme.primaryTextColor(context),
              ),
            )
          else
            Row(
              children: [
                Image.asset(
                  AppAssets.logoNoBox,
                  height: 32,
                  width: 32,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Icon(
                    Icons.music_note_rounded,
                    size: 28,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'BANSAY',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
              ],
            ),

          // Notification Bell Icon with Live Unread Counter Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(context),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppTheme.borderColor(context),
                  ),
                ),
                child: IconButton(
                  icon: Icon(
                    unreadCount > 0
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_outlined,
                    size: 22,
                    color: unreadCount > 0
                        ? accent
                        : AppTheme.primaryTextColor(context),
                  ),
                  tooltip: 'Notifications',
                  onPressed: () => NotificationCenterModal.show(context),
                ),
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -2,
                  right: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark ? AppTheme.backgroundColorDark : Colors.white,
                        width: 1.5,
                      ),
                    ),
                    constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                    child: Center(
                      child: Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Unassigned Role Banner for newly registered users
class _UnassignedRoleBanner extends ConsumerStatefulWidget {
  const _UnassignedRoleBanner();

  @override
  ConsumerState<_UnassignedRoleBanner> createState() =>
      _UnassignedRoleBannerState();
}

class _UnassignedRoleBannerState extends ConsumerState<_UnassignedRoleBanner> {
  bool _isChecking = false;

  Future<void> _refreshStatus() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      await ref.read(realtimeSyncServiceProvider).syncNow();
      if (!mounted) return;
      final updated = ref.read(authProvider);
      if (updated != null && updated.hasAssignedRole) {
        final roleNames = updated.roles.map((r) => r.displayName).toList()
          ..sort();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Role assigned (${roleNames.join(', ')})! Calendar and setlists unlocked.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Still waiting for a Music Director to assign your role.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: Color(0xFFD97706), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Welcome! You have access to the Song Library. An Admin or Music Director will assign your team role soon to unlock calendar & setlists.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: const Color(0xFFD97706),
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: _isChecking ? null : _refreshStatus,
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFD97706),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: _isChecking
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFFD97706),
                    ),
                  )
                : const Icon(Icons.refresh_rounded, size: 16),
            label: Text(
              _isChecking ? 'Checking' : 'Check',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLockedSectionCard extends StatelessWidget {
  final String message;

  const _DashboardLockedSectionCard({required this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.lock_clock_rounded,
            color: AppTheme.warningColor(context),
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.secondaryTextColor(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 1. Header Component with Dynamic Greetings & Synced User Photo (No Logout Button)
class _DashboardHeader extends ConsumerWidget {
  const _DashboardHeader();

  String _getGreeting(String firstName) {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 12) {
      return 'Good morning, $firstName!';
    } else if (hour >= 12 && hour < 17) {
      return 'Good afternoon, $firstName!';
    } else {
      return 'Good evening, $firstName!';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final user = ref.watch(authProvider);

    final userName = user?.name ?? 'Worship Team Member';
    final firstName = user?.firstName ?? 'Member';
    final isDirector = user?.isMusicDirector == true;
    final isLeader = user?.isWorshipLeader == true;
    final isAdmin = user?.isAdmin == true;

    final greeting = _getGreeting(firstName);

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.cardColorDark
                : Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppTheme.borderColor(context),
            ),
            boxShadow: AppTheme.adaptiveCardShadow(context),
          ),
          child: Row(
            children: [
              // Synced User Avatar
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFF135BEC).withValues(alpha: 0.2),
                    width: 2,
                  ),
                ),
                child: UserAvatarView(
                  avatarUrl: user?.profileImageUrl,
                  name: userName,
                  radius: 24,
                ),
              ),
              const SizedBox(width: 14),
              // Greeting Text & Synced Name & Role Badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            userName,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.secondaryTextColor(context),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isAdmin
                                ? const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.22 : 0.15)
                                : isDirector
                                    ? AppTheme.accentColor(context).withValues(alpha: isDark ? 0.20 : 0.14)
                                    : isLeader
                                        ? const Color(0xFF10B981).withValues(alpha: isDark ? 0.20 : 0.15)
                                        : AppTheme.secondaryTextColor(context).withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            isAdmin
                                ? 'Admin'
                                : isDirector
                                    ? 'Director'
                                    : isLeader
                                        ? 'Leader'
                                        : 'Member',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isAdmin
                                  ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED))
                                  : isDirector
                                      ? AppTheme.accentColor(context)
                                      : isLeader
                                          ? AppTheme.successColor(context)
                                          : AppTheme.secondaryTextColor(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Quick Actions Grid/Row
class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 340;
        final createBtn = _QuickActionButton(
          title: 'Create Setlist',
          subtitle: 'Build song list',
          icon: Icons.playlist_add_rounded,
          iconBgColor: AppTheme.accentColor(context).withValues(alpha: isDark ? 0.16 : 0.1),
          iconColor: AppTheme.accentColor(context),
          isDark: isDark,
          compact: compact,
          onTap: () {
            if (user?.canCreateSetlist == true) {
              context.push('/setlists/new');
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Create Setlist requires role assignment by an Admin or Music Director.'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
        );
        final browseBtn = _QuickActionButton(
          title: 'Browse Library',
          subtitle: 'Explore songs',
          icon: Icons.library_music_rounded,
          iconBgColor: const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.18 : 0.1),
          iconColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
          isDark: isDark,
          compact: compact,
          onTap: () {
            context.go('/songs');
          },
        );

        if (constraints.maxWidth < 310) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              createBtn,
              const SizedBox(height: 10),
              browseBtn,
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: createBtn),
            SizedBox(width: compact ? 8 : 12),
            Expanded(child: browseBtn),
          ],
        );
      },
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final bool isDark;
  final bool compact;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    required this.isDark,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.all(compact ? 10 : 14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor(context),
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.adaptiveCardShadow(context),
            border: Border.all(
              color: AppTheme.borderColor(context),
              width: 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 36 : 42,
                height: compact ? 36 : 42,
                decoration: BoxDecoration(
                  color: iconBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: compact ? 19 : 22),
              ),
              SizedBox(width: compact ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: compact ? 13 : 14,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 3. Recent Song Lists (Horizontal Carousel on phones, Multi-column Grid on tablet/desktop)
class _RecentSongLists extends ConsumerWidget {
  final bool useGrid;
  final int gridColumns;

  const _RecentSongLists({
    this.useGrid = false,
    this.gridColumns = 2,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final isLocked = user != null && !user.hasAssignedRole;
    final setlistsAsync = ref.watch(allSetlistsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Recent Song Lists',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
            ),
            if (!isLocked)
              TextButton(
                onPressed: () {
                  context.push('/setlists');
                },
                child: Text(
                  'View All',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentColor(context),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (isLocked)
          const _DashboardLockedSectionCard(
            message:
                'Setlists will unlock as soon as a Music Director assigns your team role.',
          )
        else
          setlistsAsync.when(
          data: (setlists) {
            if (setlists.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardColorDark : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.playlist_add_rounded, color: AppTheme.primaryColor),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        'No recent setlists. Tap "Create Setlist" to build one!',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            if (useGrid) {
              final visibleSetlists = setlists.take(6).toList();
              return ResponsiveIntrinsicGrid(
                columns: gridColumns,
                horizontalSpacing: 14,
                verticalSpacing: 14,
                children: visibleSetlists
                    .map(
                      (s) => _RecentSetlistCard(
                        setlist: s,
                        expandWidth: true,
                      ),
                    )
                    .toList(),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final cardWidth =
                    (constraints.maxWidth * 0.82).clamp(220.0, 280.0);
                return SizedBox(
                  height: 160,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: setlists.length,
                    separatorBuilder: (context, index) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      return _RecentSetlistCard(
                        setlist: setlists[index],
                        cardWidth: cardWidth,
                      );
                    },
                  ),
                );
              },
            );
          },
          loading: () => const SizedBox(
            height: 120,
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _RecentSetlistCard extends StatelessWidget {
  final Setlist setlist;
  final double cardWidth;
  final bool expandWidth;

  const _RecentSetlistCard({
    required this.setlist,
    this.cardWidth = 280,
    this.expandWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final isReady = setlist.status.toLowerCase() == 'ready';
    final dateStr = setlist.eventDate != null
        ? DateFormat('MMM d, yyyy').format(setlist.eventDate!)
        : 'Upcoming';

    final bgImage = setlist.coverImageUrl ??
        'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400';

    return InkWell(
      onTap: () {
        context.push('/setlists/${setlist.id}');
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: expandWidth ? double.infinity : cardWidth,
        height: 158,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppTheme.cardShadow,
          image: DecorationImage(
            image: NetworkImage(bgImage),
            fit: BoxFit.cover,
          ),
          color: const Color(0xFF1E293B),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            children: [
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Color.fromRGBO(0, 0, 0, 0.85),
                        Color.fromRGBO(0, 0, 0, 0.2),
                        Colors.transparent,
                      ],
                      stops: [0.0, 0.6, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isReady
                            ? const Color(0xFF22C55E).withValues(alpha: 0.25)
                            : const Color(0xFF3B82F6).withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isReady
                              ? const Color(0xFF22C55E).withValues(alpha: 0.5)
                              : const Color(0xFF3B82F6).withValues(alpha: 0.5),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        setlist.status,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isReady
                              ? const Color(0xFF4ADE80)
                              : const Color(0xFF60A5FA),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      setlist.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$dateStr • ${setlist.songCount} Songs',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: const Color(0xFFCBD5E1),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 4. Upcoming Services (Vertical List from Database)
class _UpcomingServices extends ConsumerWidget {
  const _UpcomingServices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final isLocked = user != null && !user.hasAssignedRole;
    final eventsAsync = ref.watch(eventsStreamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Upcoming Services',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
            ),
            if (!isLocked)
              TextButton(
                onPressed: () {
                  context.go('/calendar');
                },
                child: Text(
                  'Full Calendar',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.accentColor(context),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (isLocked)
          const _DashboardLockedSectionCard(
            message:
                'Upcoming services and calendar access will unlock after your role is assigned.',
          )
        else
          eventsAsync.when(
          data: (events) {
            if (events.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardColorDark : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                ),
                child: Center(
                  child: Text(
                    'No upcoming services scheduled.',
                    style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate, fontSize: 13),
                  ),
                ),
              );
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: events.length > 5 ? 5 : events.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _UpcomingServiceCard(event: events[index]);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, __) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _UpcomingServiceCard extends StatelessWidget {
  final Event event;

  const _UpcomingServiceCard({required this.event});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isConfirmed = event.isConfirmed;

    final months = [
      'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
      'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'
    ];
    final monthStr = months[event.dateTime.month - 1];
    final dayStr = event.dateTime.day.toString().padLeft(2, '0');

    return InkWell(
      onTap: () {
        context.push('/calendar/${event.id}');
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(14),
          boxShadow: AppTheme.adaptiveCardShadow(context),
          border: Border.all(
            color: AppTheme.borderColor(context),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDark
                    ? AppTheme.primaryAccentDark.withValues(alpha: 0.14)
                    : const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    monthStr,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.accentColor(context),
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    dayStr,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.accentColor(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTextColor(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '${event.location} • ${event.startTime}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.secondaryTextColor(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isConfirmed
                    ? (isDark
                        ? const Color(0xFF10B981).withValues(alpha: 0.18)
                        : const Color(0xFFDCFCE7))
                    : (isDark
                        ? const Color(0xFFF59E0B).withValues(alpha: 0.18)
                        : const Color(0xFFFEF3C7)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isConfirmed ? 'Confirmed' : 'Scheduled',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isConfirmed
                      ? AppTheme.successColor(context)
                      : AppTheme.warningColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
