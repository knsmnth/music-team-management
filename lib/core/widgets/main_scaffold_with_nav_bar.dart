import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/app_update/domain/providers/app_update_provider.dart';
import '../../features/app_update/presentation/widgets/update_available_dialog.dart';
import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/notifications/domain/providers/notification_providers.dart';
import '../../features/notifications/domain/services/schedule_notification_service.dart';
import 'pwa_install_banner.dart';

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
    extends ConsumerState<MainScaffoldWithNavBar> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(appUpdateProvider.notifier).initializeAndAutoCheck();
        ref
            .read(scheduleNotificationServiceProvider)
            .checkAndDispatchThreeDayReminders(currentUser: ref.read(authProvider))
            .then((dispatched) {
          if (dispatched > 0 && mounted) {
            ref.read(notificationsRefreshTriggerProvider.notifier).state++;
          }
        }).catchError((_) {});
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final updateState = ref.watch(appUpdateProvider);

    ref.listen<AppUpdateState>(appUpdateProvider, (previous, next) {
      final triggered = next.shouldShowStartupPrompt &&
          !(previous?.shouldShowStartupPrompt ?? false);
      if (triggered && next.latestVersion != null && mounted) {
        ref.read(appUpdateProvider.notifier).consumeStartupPrompt();
        UpdateAvailableDialog.show(context);
      }
    });

    return Scaffold(
      body: Column(
        children: [
          const PwaInstallBanner(),
          Expanded(child: widget.navigationShell),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: widget.navigationShell.currentIndex,
          onDestinationSelected: (index) => _onItemTapped(context, index),
          elevation: 0,
          backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
          indicatorColor: theme.primaryColor.withValues(alpha: 0.1),
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined, color: theme.colorScheme.secondary),
              selectedIcon: Icon(Icons.dashboard, color: theme.primaryColor),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.music_note_outlined, color: theme.colorScheme.secondary),
              selectedIcon: Icon(Icons.music_note, color: theme.primaryColor),
              label: 'Songs',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_today_outlined, color: theme.colorScheme.secondary),
              selectedIcon: Icon(Icons.calendar_today, color: theme.primaryColor),
              label: 'Calendar',
            ),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: updateState.hasAvailableUpdate,
                child: Icon(Icons.person_outline, color: theme.colorScheme.secondary),
              ),
              selectedIcon: Badge(
                isLabelVisible: updateState.hasAvailableUpdate,
                child: Icon(Icons.person, color: theme.primaryColor),
              ),
              label: 'Profile',
            ),
          ],
        ),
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
