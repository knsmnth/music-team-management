import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../features/app_update/domain/providers/app_update_provider.dart';
import '../../features/app_update/presentation/widgets/update_available_dialog.dart';
import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/notifications/domain/providers/notification_providers.dart';
import '../../features/notifications/domain/services/schedule_notification_service.dart';
import '../../features/notifications/presentation/widgets/notification_center_modal.dart';
import '../../features/profile/domain/entities/user_profile.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../constants/app_assets.dart';
import '../responsive/responsive_breakpoints.dart';
import '../services/realtime_sync_service.dart';
import '../theme/app_theme.dart';
import 'pwa_install_banner.dart';
import 'user_avatar_view.dart';

class MainScaffoldWithNavBar extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffoldWithNavBar({
    super.key,
    required this.navigationShell,
  });

  @override
  ConsumerState<MainScaffoldWithNavBar> createState() =>
      _MainScaffoldWithNavBarState();
}

class _MainScaffoldWithNavBarState
    extends ConsumerState<MainScaffoldWithNavBar>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final currentUser = ref.read(authProvider);
        ref.read(realtimeSyncServiceProvider).syncForUser(currentUser);
        ref.read(appUpdateProvider.notifier).initializeAndAutoCheck();
        ref
            .read(scheduleNotificationServiceProvider)
            .checkAndDispatchThreeDayReminders(
              currentUser: currentUser,
            )
            .then((dispatched) {
          if (dispatched > 0 && mounted) {
            ref.read(notificationsRefreshTriggerProvider.notifier).state++;
          }
        }).catchError((_) {});
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      ref.read(realtimeSyncServiceProvider).syncNow();
    }
  }

  @override
  Widget build(BuildContext context) {
    final updateState = ref.watch(appUpdateProvider);

    ref.listen<UserProfile?>(authProvider, (previous, next) {
      final syncService = ref.read(realtimeSyncServiceProvider);
      syncService.syncForUser(next);
      if (previous != null &&
          next != null &&
          !setEquals(previous.roles, next.roles)) {
        syncService.refreshDependentProviders();
      }
    });

    ref.listen<AppUpdateState>(appUpdateProvider, (previous, next) {
      final triggered = next.shouldShowStartupPrompt &&
          !(previous?.shouldShowStartupPrompt ?? false);
      if (triggered && next.latestVersion != null && mounted) {
        ref.read(appUpdateProvider.notifier).consumeStartupPrompt();
        UpdateAvailableDialog.show(context);
      }
    });

    final navItems = [
      const CurvedNavBarItem(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        activeIcon: Icons.dashboard_rounded,
      ),
      const CurvedNavBarItem(
        label: 'Songs',
        icon: Icons.music_note_outlined,
        activeIcon: Icons.music_note_rounded,
      ),
      const CurvedNavBarItem(
        label: 'Calendar',
        icon: Icons.calendar_today_outlined,
        activeIcon: Icons.calendar_today_rounded,
      ),
      CurvedNavBarItem(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        showBadge: updateState.hasAvailableUpdate,
      ),
    ];

    final responsive = context.responsive;
    final unreadCount = ref.watch(unreadNotificationCountProvider);
    final currentUser = ref.watch(authProvider);

    final bodyContent = Column(
      children: [
        const PwaInstallBanner(),
        Expanded(child: widget.navigationShell),
      ],
    );

    if (responsive.isPhone) {
      return Scaffold(
        body: bodyContent,
        bottomNavigationBar: CurvedNotchedNavBar(
          selectedIndex: widget.navigationShell.currentIndex,
          items: navItems,
          onItemSelected: (index) => _onItemTapped(context, index),
        ),
      );
    }

    final isDesktopSidebar = responsive.isDesktopOrLaptop;
    final sidebarWidth = responsive.isDesktop
        ? ResponsiveBreakpoints.desktopSidebarWidth
        : ResponsiveBreakpoints.laptopSidebarWidth;

    return Scaffold(
      body: Row(
        children: [
          if (isDesktopSidebar)
            _ExpandedDesktopSidebar(
              width: sidebarWidth,
              selectedIndex: widget.navigationShell.currentIndex,
              items: navItems,
              unreadNotificationCount: unreadCount,
              hasUpdate: updateState.hasAvailableUpdate,
              user: currentUser,
              onItemSelected: (index) => _onItemTapped(context, index),
              onOpenNotifications: () => NotificationCenterModal.show(context),
              onOpenSettings: () => SettingsPage.open(context),
            )
          else
            _CompactTabletNavRail(
              selectedIndex: widget.navigationShell.currentIndex,
              items: navItems,
              unreadNotificationCount: unreadCount,
              hasUpdate: updateState.hasAvailableUpdate,
              onItemSelected: (index) => _onItemTapped(context, index),
              onOpenNotifications: () => NotificationCenterModal.show(context),
              onOpenSettings: () => SettingsPage.open(context),
            ),
          Expanded(child: bodyContent),
        ],
      ),
    );
  }

  void _onItemTapped(BuildContext context, int index) {
    // Navigate to the selected branch.
    // If the user taps the active tab again, it resets the tab navigation stack (initialLocation: true).
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }
}

/// Data model for each tab in [CurvedNotchedNavBar].
class CurvedNavBarItem {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool showBadge;

  const CurvedNavBarItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.showBadge = false,
  });
}

/// Floating rounded bottom navigation bar with a smooth, sliding concave U-notch
/// and a rising Bansay Royal Blue circular active indicator.
class CurvedNotchedNavBar extends StatefulWidget {
  final int selectedIndex;
  final List<CurvedNavBarItem> items;
  final ValueChanged<int> onItemSelected;

  const CurvedNotchedNavBar({
    super.key,
    required this.selectedIndex,
    required this.items,
    required this.onItemSelected,
  });

  @override
  State<CurvedNotchedNavBar> createState() => _CurvedNotchedNavBarState();
}

class _CurvedNotchedNavBarState extends State<CurvedNotchedNavBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _positionAnimation;
  late double _currentPosition;

  @override
  void initState() {
    super.initState();
    _currentPosition = widget.selectedIndex.toDouble();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _positionAnimation = AlwaysStoppedAnimation<double>(_currentPosition);
  }

  @override
  void didUpdateWidget(covariant CurvedNotchedNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final startPos = _positionAnimation.value;
      final endPos = widget.selectedIndex.toDouble();
      _positionAnimation = Tween<double>(begin: startPos, end: endPos).animate(
        CurvedAnimation(
          parent: _controller,
          curve: Curves.easeOutCubic,
        ),
      );
      _currentPosition = endPos;
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final barBg = isDark ? AppTheme.cardColorDark : Colors.white;
    final barBorder = AppTheme.borderColor(context);
    const activeCircleColor = AppTheme.primaryColor;
    final inactiveIconColor = AppTheme.secondaryTextColor(context);
    final activeLabelColor = AppTheme.accentColor(context);

    final screenSize = MediaQuery.sizeOf(context);
    final isCompact = screenSize.width < ResponsiveBreakpoints.compactPhoneMax;
    final isShortLandscape =
        screenSize.height < ResponsiveBreakpoints.shortHeightMax &&
            screenSize.width > screenSize.height;

    final double barHeight = isShortLandscape ? 58.0 : 66.0;
    final double bubbleRadius = isShortLandscape ? 20.0 : 22.0;
    final double bubbleProtrusion = isShortLandscape ? 11.0 : 14.0;
    final double totalHeight = barHeight + bubbleProtrusion;
    final double innerHorizontalPadding = isCompact ? 6.0 : 12.0;
    const double cornerRadius = 20.0;
    final double notchHalfWidth = isCompact ? 28.0 : 32.0;
    final double notchDepth = isShortLandscape ? 31.0 : 36.0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isCompact ? 10 : 16,
          isShortLandscape ? 2 : 4,
          isCompact ? 10 : 16,
          isShortLandscape ? 6 : 12,
        ),
        child: SizedBox(
          height: totalHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final barWidth = constraints.maxWidth;
              final itemCount = widget.items.length;
              final usableWidth =
                  math.max(0.0, barWidth - innerHorizontalPadding * 2);
              final slotWidth = itemCount > 0 ? usableWidth / itemCount : 0.0;

              return AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final animPos = _positionAnimation.value;
                  final centerX =
                      innerHorizontalPadding + slotWidth * (animPos + 0.5);

                  // Gentle arc lift during travel for organic liquid feel
                  final travelProgress = _controller.isAnimating
                      ? math.sin(_controller.value * math.pi)
                      : 0.0;
                  final bubbleTop = 2.0 + travelProgress * 2.5;

                  final activeItem = widget.items[
                      widget.selectedIndex.clamp(0, widget.items.length - 1)];

                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // 1. Curved notched floating pill bar surface + shadow
                      Positioned(
                        left: 0,
                        right: 0,
                        top: bubbleProtrusion,
                        height: barHeight,
                        child: CustomPaint(
                          painter: _CurvedNotchBarPainter(
                            notchCenterX: centerX,
                            notchHalfWidth: notchHalfWidth,
                            notchDepth: notchDepth,
                            cornerRadius: cornerRadius,
                            fillColor: barBg,
                            borderColor: barBorder,
                            isDark: isDark,
                          ),
                        ),
                      ),

                      // 2. Floating Royal Blue circular active bubble
                      Positioned(
                        left: centerX - bubbleRadius,
                        top: bubbleTop,
                        width: bubbleRadius * 2,
                        height: bubbleRadius * 2,
                        child: IgnorePointer(
                          child: Container(
                            decoration: BoxDecoration(
                              color: activeCircleColor,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: activeCircleColor.withValues(
                                    alpha: isDark ? 0.42 : 0.34,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Center(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                transitionBuilder: (child, anim) =>
                                    ScaleTransition(
                                  scale: Tween<double>(begin: 0.78, end: 1.0)
                                      .animate(anim),
                                  child: FadeTransition(
                                    opacity: anim,
                                    child: child,
                                  ),
                                ),
                                child: Badge(
                                  key: ValueKey<int>(widget.selectedIndex),
                                  isLabelVisible: activeItem.showBadge,
                                  backgroundColor: const Color(0xFFEF4444),
                                  child: Icon(
                                    activeItem.activeIcon,
                                    color: Colors.white,
                                    size: 23,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // 3. Interactive tab slots (inactive icons + active label below notch)
                      Positioned(
                        left: innerHorizontalPadding,
                        right: innerHorizontalPadding,
                        top: bubbleProtrusion,
                        height: barHeight,
                        child: Row(
                          children: [
                            for (int i = 0; i < itemCount; i++)
                              Expanded(
                                child: _CurvedNavSlot(
                                  item: widget.items[i],
                                  isSelected: i == widget.selectedIndex,
                                  distanceToNotch: (animPos - i).abs(),
                                  inactiveIconColor: inactiveIconColor,
                                  activeLabelColor: activeLabelColor,
                                  onTap: () => widget.onItemSelected(i),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

class _CurvedNavSlot extends StatelessWidget {
  final CurvedNavBarItem item;
  final bool isSelected;
  final double distanceToNotch;
  final Color inactiveIconColor;
  final Color activeLabelColor;
  final VoidCallback onTap;

  const _CurvedNavSlot({
    required this.item,
    required this.isSelected,
    required this.distanceToNotch,
    required this.inactiveIconColor,
    required this.activeLabelColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Fade out inactive icon smoothly as the sliding notch passes over it
    final inactiveIconOpacity =
        ((distanceToNotch - 0.25) / 0.45).clamp(0.0, 1.0);

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.expand(
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (!isSelected)
                  Opacity(
                    opacity: inactiveIconOpacity,
                    child: Badge(
                      isLabelVisible: item.showBadge,
                      backgroundColor: const Color(0xFFEF4444),
                      child: Icon(
                        item.icon,
                        size: 24,
                        color: inactiveIconColor,
                      ),
                    ),
                  ),
                if (isSelected)
                  Positioned(
                    bottom: 7,
                    left: 2,
                    right: 2,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 180),
                      opacity: distanceToNotch < 0.25 ? 1.0 : 0.0,
                      child: Text(
                        item.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: activeLabelColor,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CurvedNotchBarPainter extends CustomPainter {
  final double notchCenterX;
  final double notchHalfWidth;
  final double notchDepth;
  final double cornerRadius;
  final Color fillColor;
  final Color borderColor;
  final bool isDark;

  const _CurvedNotchBarPainter({
    required this.notchCenterX,
    required this.notchHalfWidth,
    required this.notchDepth,
    required this.cornerRadius,
    required this.fillColor,
    required this.borderColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = math.min(cornerRadius, h / 2);

    // Keep notch lips safely inside the top rounded corners
    final clampedCenter = notchCenterX.clamp(
      r + notchHalfWidth * 0.55,
      w - r - notchHalfWidth * 0.55,
    );
    final notchLeft = math.max(r * 0.85, clampedCenter - notchHalfWidth);
    final notchRight = math.min(w - r * 0.85, clampedCenter + notchHalfWidth);
    final actualHalfW = (notchRight - notchLeft) / 2;
    final shoulderControl = actualHalfW * 0.42;
    final bottomControl = actualHalfW * 0.56;

    final topLeftR = math.min(r, notchLeft);
    final topRightR = math.min(r, w - notchRight);

    final path = Path()
      ..moveTo(0, topLeftR)
      ..quadraticBezierTo(0, 0, topLeftR, 0)
      ..lineTo(notchLeft, 0)
      // Smooth concave U-shaped cradle descending into the bar
      ..cubicTo(
        notchLeft + shoulderControl,
        0,
        clampedCenter - bottomControl,
        notchDepth,
        clampedCenter,
        notchDepth,
      )
      // Smooth concave ascent back to the flat top edge
      ..cubicTo(
        clampedCenter + bottomControl,
        notchDepth,
        notchRight - shoulderControl,
        0,
        notchRight,
        0,
      )
      ..lineTo(w - topRightR, 0)
      ..quadraticBezierTo(w, 0, w, topRightR)
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..close();

    // Soft floating elevation shadow
    canvas.drawShadow(
      path,
      Colors.black.withValues(alpha: isDark ? 0.48 : 0.14),
      isDark ? 12 : 10,
      true,
    );

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _CurvedNotchBarPainter oldDelegate) {
    return oldDelegate.notchCenterX != notchCenterX ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.isDark != isDark;
  }
}

/// Compact vertical navigation rail shown on Tablets / iPads (600–1023dp).
class _CompactTabletNavRail extends StatelessWidget {
  final int selectedIndex;
  final List<CurvedNavBarItem> items;
  final int unreadNotificationCount;
  final bool hasUpdate;
  final ValueChanged<int> onItemSelected;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;

  const _CompactTabletNavRail({
    required this.selectedIndex,
    required this.items,
    required this.unreadNotificationCount,
    required this.hasUpdate,
    required this.onItemSelected,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    return Container(
      width: ResponsiveBreakpoints.tabletRailWidth,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        border: Border(
          right: BorderSide(color: AppTheme.dividerColor(context), width: 1),
        ),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 28),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        // Brand mark
                        Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: Semantics(
                            label: 'Bansay',
                            child: Container(
                              width: 44,
                              height: 44,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(
                                  alpha: isDark ? 0.16 : 0.08,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Image.asset(
                                AppAssets.logoNoBox,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.music_note_rounded,
                                  color: accent,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Primary destinations
                        for (int i = 0; i < items.length; i++) ...[
                          _TabletRailDestination(
                            item: items[i],
                            isSelected: i == selectedIndex,
                            onTap: () => onItemSelected(i),
                          ),
                          if (i < items.length - 1) const SizedBox(height: 8),
                        ],
                      ],
                    ),
                    // Bottom utility buttons
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        children: [
                          Divider(
                            color: AppTheme.dividerColor(context),
                            height: 16,
                          ),
                          Tooltip(
                            message: 'Notifications',
                            child: IconButton(
                              onPressed: onOpenNotifications,
                              icon: Badge(
                                isLabelVisible: unreadNotificationCount > 0,
                                label: Text(
                                  unreadNotificationCount > 99
                                      ? '99+'
                                      : '$unreadNotificationCount',
                                  style: const TextStyle(fontSize: 10),
                                ),
                                backgroundColor: const Color(0xFFEF4444),
                                child: Icon(
                                  unreadNotificationCount > 0
                                      ? Icons.notifications_active_rounded
                                      : Icons.notifications_outlined,
                                  color: unreadNotificationCount > 0
                                      ? accent
                                      : AppTheme.secondaryTextColor(context),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Tooltip(
                            message: 'App Settings',
                            child: IconButton(
                              onPressed: onOpenSettings,
                              icon: Badge(
                                isLabelVisible: hasUpdate,
                                backgroundColor: const Color(0xFFEF4444),
                                child: Icon(
                                  Icons.settings_outlined,
                                  color: AppTheme.secondaryTextColor(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _TabletRailDestination extends StatelessWidget {
  final CurvedNavBarItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabletRailDestination({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final inactiveColor = AppTheme.secondaryTextColor(context);

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 48,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark
                              ? AppTheme.primaryColor.withValues(alpha: 0.28)
                              : AppTheme.primaryColor)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Badge(
                        isLabelVisible: item.showBadge,
                        backgroundColor: const Color(0xFFEF4444),
                        child: Icon(
                          isSelected ? item.activeIcon : item.icon,
                          size: 22,
                          color: isSelected
                              ? (isDark ? AppTheme.primaryAccentDark : Colors.white)
                              : inactiveColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? accent : inactiveColor,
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
}

/// Expanded branded left navigation sidebar shown on Laptops & Desktops (>= 1024dp).
class _ExpandedDesktopSidebar extends StatelessWidget {
  final double width;
  final int selectedIndex;
  final List<CurvedNavBarItem> items;
  final int unreadNotificationCount;
  final bool hasUpdate;
  final UserProfile? user;
  final ValueChanged<int> onItemSelected;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenSettings;

  const _ExpandedDesktopSidebar({
    required this.width,
    required this.selectedIndex,
    required this.items,
    required this.unreadNotificationCount,
    required this.hasUpdate,
    required this.user,
    required this.onItemSelected,
    required this.onOpenNotifications,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    final roleLabel = user?.isAdmin == true
        ? 'Admin'
        : user?.isMusicDirector == true
            ? 'Director'
            : user?.isWorshipLeader == true
                ? 'Leader'
                : 'Member';

    return Container(
      width: width,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        border: Border(
          right: BorderSide(color: AppTheme.dividerColor(context), width: 1),
        ),
      ),
      child: SafeArea(
        right: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(0, constraints.maxHeight - 32),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top: Brand + Primary Navigation
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                padding: const EdgeInsets.all(5),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withValues(
                                    alpha: isDark ? 0.18 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Image.asset(
                                  AppAssets.logoNoBox,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.music_note_rounded,
                                    color: accent,
                                    size: 22,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BANSAY',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.4,
                                        color: AppTheme.primaryTextColor(context),
                                      ),
                                    ),
                                    Text(
                                      'Worship Team Hub',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.secondaryTextColor(context),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'NAVIGATION',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: AppTheme.secondaryTextColor(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (int i = 0; i < items.length; i++) ...[
                          _DesktopSidebarNavTile(
                            item: items[i],
                            isSelected: i == selectedIndex,
                            onTap: () => onItemSelected(i),
                          ),
                          const SizedBox(height: 4),
                        ],
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'QUICK ACCESS',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: AppTheme.secondaryTextColor(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _DesktopSidebarActionTile(
                          icon: unreadNotificationCount > 0
                              ? Icons.notifications_active_rounded
                              : Icons.notifications_outlined,
                          label: 'Notifications',
                          badgeText: unreadNotificationCount > 0
                              ? (unreadNotificationCount > 99
                                  ? '99+'
                                  : '$unreadNotificationCount')
                              : null,
                          onTap: onOpenNotifications,
                        ),
                        const SizedBox(height: 4),
                        _DesktopSidebarActionTile(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          showDotBadge: hasUpdate,
                          onTap: onOpenSettings,
                        ),
                      ],
                    ),

                    // Bottom: User Identity Summary Card
                    if (user != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => onItemSelected(3),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.elevatedSurfaceColor(context),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppTheme.borderColor(context),
                                ),
                              ),
                              child: Row(
                                children: [
                                  UserAvatarView(
                                    avatarUrl: user!.profileImageUrl,
                                    name: user!.name,
                                    radius: 18,
                                    fontSize: 13,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user!.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryTextColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          roleLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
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

class _DesktopSidebarNavTile extends StatelessWidget {
  final CurvedNavBarItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _DesktopSidebarNavTile({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final inactiveColor = AppTheme.secondaryTextColor(context);
    final activeBg = isDark
        ? AppTheme.primaryColor.withValues(alpha: 0.24)
        : AppTheme.primaryColor;
    final activeFg = isDark ? AppTheme.primaryAccentDark : Colors.white;

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: isSelected ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Badge(
                  isLabelVisible: item.showBadge,
                  backgroundColor: const Color(0xFFEF4444),
                  child: Icon(
                    isSelected ? item.activeIcon : item.icon,
                    size: 20,
                    color: isSelected ? activeFg : inactiveColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected
                          ? activeFg
                          : AppTheme.primaryTextColor(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopSidebarActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? badgeText;
  final bool showDotBadge;
  final VoidCallback onTap;

  const _DesktopSidebarActionTile({
    required this.icon,
    required this.label,
    this.badgeText,
    this.showDotBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Badge(
                isLabelVisible: showDotBadge,
                backgroundColor: const Color(0xFFEF4444),
                child: Icon(
                  icon,
                  size: 20,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeText!,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
