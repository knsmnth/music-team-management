import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class MainScaffoldWithNavBar extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainScaffoldWithNavBar({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: navigationShell,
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
          selectedIndex: navigationShell.currentIndex,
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
              icon: Icon(Icons.person_outline, color: theme.colorScheme.secondary),
              selectedIcon: Icon(Icons.person, color: theme.primaryColor),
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
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }
}
