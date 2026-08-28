import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/auth/presentation/landing_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/service_calendar/presentation/create_event_screen.dart';
import '../../features/service_calendar/presentation/pages/calendar_page.dart';
import '../../features/service_calendar/presentation/pages/event_detail_page.dart';
import '../../features/setlists/presentation/pages/setlist_detail_page.dart';
import '../../features/setlists/presentation/pages/setlists_gallery_screen.dart';
import '../../features/setlists/presentation/setlist_builder_screen.dart';
import '../../features/song_library/domain/entities/song.dart';
import '../../features/song_library/presentation/pages/add_edit_song_page.dart';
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

/// Listenable adapter that triggers GoRouter redirect evaluation when auth state changes
class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(
      authProvider,
      (_, __) => notifyListeners(),
    );
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

/// Global Router Provider configuration managed by Riverpod.
/// Enforces authentication route guarding and role-based redirects.
final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/landing',
    refreshListenable: notifier,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final user = ref.read(authProvider);
      final isPublicRoute = state.matchedLocation == '/landing' ||
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';

      // 1. Unauthenticated user trying to access private routes -> Redirect to /landing
      if (user == null && !isPublicRoute) {
        return '/landing';
      }

      // 2. Authenticated user trying to access public auth routes -> Redirect to /dashboard
      if (user != null && isPublicRoute) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      // Public Landing & Auth Routes
      GoRoute(
        path: '/landing',
        builder: (context, state) => const LandingScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Global Setlist Routes (Fullscreen)
      GoRoute(
        path: '/setlists',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const SetlistsGalleryScreen(),
        routes: [
          GoRoute(
            path: 'new',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) => const SetlistBuilderScreen(eventId: ''),
          ),
          GoRoute(
            path: ':setlistId',
            parentNavigatorKey: rootNavigatorKey,
            builder: (context, state) {
              final setlistId = state.pathParameters['setlistId'] ?? '';
              return SetlistDetailPage(setlistId: setlistId);
            },
          ),
        ],
      ),

      // Persistent Bottom Navigation Bar Shell (Protected Routes)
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
                  // Fullscreen Add New Song Route using rootNavigatorKey
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final songExtra = state.extra is Song ? state.extra as Song : null;
                      return AddEditSongPage(existingSong: songExtra);
                    },
                  ),
                  // Fullscreen Edit Song Route using rootNavigatorKey
                  GoRoute(
                    path: ':songId/edit',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final songExtra = state.extra is Song ? state.extra as Song : null;
                      return AddEditSongPage(existingSong: songExtra);
                    },
                  ),
                  // Fullscreen Song Detail Route using rootNavigatorKey
                  GoRoute(
                    path: ':songId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final songId = state.pathParameters['songId'] ?? '';
                      final songExtra = state.extra is Song ? state.extra as Song : null;
                      return SongDetailPage(
                        songId: songId,
                        initialSong: songExtra,
                      );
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
                  // Create New Event Route (Music Director Only)
                  GoRoute(
                    path: 'new',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final initialDate = state.extra is DateTime ? state.extra as DateTime : null;
                      return CreateEventScreen(initialDate: initialDate);
                    },
                  ),
                  // Fullscreen Event Detail Route using rootNavigatorKey
                  GoRoute(
                    path: ':eventId',
                    parentNavigatorKey: rootNavigatorKey,
                    builder: (context, state) {
                      final eventId = state.pathParameters['eventId'] ?? '';
                      return EventDetailPage(eventId: eventId);
                    },
                    routes: [
                      GoRoute(
                        path: 'setlist',
                        parentNavigatorKey: rootNavigatorKey,
                        builder: (context, state) {
                          final eventId = state.pathParameters['eventId'] ?? '';
                          return SetlistBuilderScreen(eventId: eventId);
                        },
                      ),
                    ],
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
