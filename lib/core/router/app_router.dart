import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/service_calendar/presentation/pages/calendar_page.dart';
import '../../features/service_calendar/presentation/pages/event_detail_page.dart';
import '../../features/song_library/presentation/pages/song_detail_page.dart';
import '../../features/song_library/presentation/pages/song_library_page.dart';
import '../widgets/main_scaffold_with_nav_bar.dart';

// Root Navigator Key for global navigator commands and overlay sheets
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

// Shell branches navigator keys to track stack state independently per tab
final GlobalKey<NavigatorState> dashboardNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'dashboard_nav');
final GlobalKey<NavigatorState> songsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'songs_nav');
final GlobalKey<NavigatorState> calendarNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'calendar_nav');
final GlobalKey<NavigatorState> profileNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'profile_nav');

/// Global Router Provider configuration managed by Riverpod.
/// Allowing other providers to listen to authentication or user status changes later for redirect guards.
final goRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/dashboard',
    debugLogDiagnostics: true,
    routes: [
      // Persistent Bottom Navigation Bar Shell
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainScaffoldWithNavBar(navigationShell: navigationShell);
        },
        branches: [
          // Branch 1: Dashboard
          StatefulShellBranch(
            navigatorKey: dashboardNavigatorKey,
            routes: [
              GoRoute(
                path: '/dashboard',
                builder: (context, state) => const DashboardPage(),
              ),
            ],
          ),
          // Branch 2: Song Library
          StatefulShellBranch(
            navigatorKey: songsNavigatorKey,
            routes: [
              GoRoute(
                path: '/songs',
                builder: (context, state) => const SongLibraryPage(),
                routes: [
                  // Fullscreen Song Detail Route using rootNavigatorKey
                  GoRoute(
                    path: ':songId',
                    parentNavigatorKey: rootNavigatorKey, // Pushes on top of main bottom nav bar
                    builder: (context, state) {
                      final songId = state.pathParameters['songId'] ?? '';
                      return SongDetailPage(songId: songId);
                    },
                  ),
                ],
              ),
            ],
          ),
          // Branch 3: Service Calendar
          StatefulShellBranch(
            navigatorKey: calendarNavigatorKey,
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarPage(),
                routes: [
                  // Fullscreen Event Detail Route using rootNavigatorKey
                  GoRoute(
                    path: ':eventId',
                    parentNavigatorKey: rootNavigatorKey, // Pushes on top of main bottom nav bar
                    builder: (context, state) {
                      final eventId = state.pathParameters['eventId'] ?? '';
                      return EventDetailPage(eventId: eventId);
                    },
                  ),
                ],
              ),
            ],
          ),
          // Branch 4: Profile
          StatefulShellBranch(
            navigatorKey: profileNavigatorKey,
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
