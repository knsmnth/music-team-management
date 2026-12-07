import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/entities/auth_callback_info.dart';
import '../../features/auth/domain/providers/auth_provider.dart';
import '../../features/auth/presentation/auth_callback_screen.dart';
import '../../features/auth/presentation/landing_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/auth/presentation/reset_password_screen.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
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
import '../theme/app_theme.dart';
import '../widgets/main_scaffold_with_nav_bar.dart';

// Root Navigator Key for global navigator commands and overlay sheets
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

// Shell branches navigator keys to track stack state independently per tab
final GlobalKey<NavigatorState> dashboardNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'dashboard_nav');
final GlobalKey<NavigatorState> songsNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'songs_nav');
final GlobalKey<NavigatorState> calendarNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'calendar_nav');
final GlobalKey<NavigatorState> profileNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'profile_nav');

/// Listenable adapter that triggers GoRouter redirect evaluation when auth or
/// password recovery state changes.
class RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  RouterNotifier(this._ref) {
    _ref.listen(
      authProvider,
      (_, __) => notifyListeners(),
    );
    _ref.listen(
      passwordRecoveryModeProvider,
      (_, __) => notifyListeners(),
    );
    _ref.listen(
      authCallbackErrorProvider,
      (_, __) => notifyListeners(),
    );
    _ref.listen(
      authCallbackSuccessTypeProvider,
      (_, __) => notifyListeners(),
    );
  }
}

final routerNotifierProvider = Provider<RouterNotifier>((ref) {
  return RouterNotifier(ref);
});

/// Global Router Provider configuration managed by Riverpod.
/// Enforces authentication route guarding, password recovery flow routing, and
/// resilient fallback handling for Supabase email callbacks.
final goRouterProvider = Provider<GoRouter>((ref) {
  final notifier = ref.watch(routerNotifierProvider);

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/landing',
    refreshListenable: notifier,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final user = ref.read(authProvider);
      final isPasswordRecovery = ref.read(passwordRecoveryModeProvider);
      final callbackError = ref.read(authCallbackErrorProvider);
      final callbackSuccessType = ref.read(authCallbackSuccessTypeProvider);
      final initialCallbackInfo = ref.read(initialAuthCallbackInfoProvider);
      final location = state.matchedLocation;
      final incomingCallbackInfo = AuthCallbackInfo.fromUri(state.uri);
      final hasPendingTokenHash =
          incomingCallbackInfo.hasTokenHash || initialCallbackInfo.hasTokenHash;

      // 1. Active password recovery session always routes to /reset-password
      if (isPasswordRecovery) {
        return location == '/reset-password' ? null : '/reset-password';
      }

      // 2. Auth callback route stays active while waiting for 1-tap token_hash
      // confirmation, displaying the post-confirmation success card, or showing errors.
      if (location == '/auth/callback') {
        if (callbackSuccessType != null) {
          return null;
        }
        if (incomingCallbackInfo.hasTokenHash) {
          return null;
        }
        if (user != null) {
          return '/dashboard';
        }
        return null;
      }

      // 3. Incoming token_hash or auth payload on another path -> /auth/callback
      if (incomingCallbackInfo.hasTokenHash ||
          (user == null && incomingCallbackInfo.hasAuthPayload)) {
        return state.uri.hasQuery
            ? '/auth/callback?${state.uri.query}'
            : '/auth/callback';
      }

      // 4. Pre-captured web auth callback error or token_hash -> /auth/callback
      if (location == '/landing' &&
          ((user == null && callbackError != null) ||
              (user == null && hasPendingTokenHash))) {
        return '/auth/callback';
      }

      // 5. /reset-password without active recovery mode -> redirect cleanly
      if (location == '/reset-password') {
        return user != null ? '/dashboard' : '/login';
      }

      final isPublicRoute = location == '/landing' ||
          location == '/login' ||
          location == '/register';

      // 6. Unauthenticated user trying to access private routes -> Redirect to /landing
      if (user == null && !isPublicRoute) {
        return '/landing';
      }

      // 7. Authenticated user trying to access public auth routes -> Redirect to /dashboard
      if (user != null && isPublicRoute) {
        return '/dashboard';
      }

      return null;
    },
    errorBuilder: (context, state) {
      if (state.uri.path == '/settings') {
        return const SettingsPage();
      }
      return _UnknownRouteRedirectScreen(uri: state.uri);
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
      GoRoute(
        path: '/auth/callback',
        builder: (context, state) => AuthCallbackScreen(uri: state.uri),
      ),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => const ResetPasswordScreen(),
      ),

      // Global Settings Route (Fullscreen)
      GoRoute(
        path: '/settings',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => SettingsPage(
          initialAssignMemberId: state.uri.queryParameters['assignMemberId'],
        ),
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
                      final extra = state.extra;
                      if (extra is SongDetailRouteArgs) {
                        return SongDetailPage(
                          songId: songId,
                          initialSong: extra.song,
                          setlistTransposeScopeKey: extra.setlistTransposeScopeKey,
                          setlistTitle: extra.setlistTitle,
                          onTransposeChanged: extra.onTransposeChanged,
                          setlistQueue: extra.setlistQueue,
                          initialQueueIndex: extra.initialQueueIndex,
                          pickerCategoryName: extra.pickerCategoryName,
                          onAddToSetlistCategory: extra.onAddToSetlistCategory,
                          setlistVideoAttachments: extra.setlistVideoAttachments,
                        );
                      }
                      final songExtra = extra is Song ? extra : null;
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

/// Graceful fallback for any unrecognized path or legacy Supabase redirect
/// location (e.g. `/sb` or malformed hash fragments) so users never see a raw
/// GoRouter `Page Not Found` exception screen.
class _UnknownRouteRedirectScreen extends ConsumerStatefulWidget {
  final Uri uri;

  const _UnknownRouteRedirectScreen({required this.uri});

  @override
  ConsumerState<_UnknownRouteRedirectScreen> createState() =>
      _UnknownRouteRedirectScreenState();
}

class _UnknownRouteRedirectScreenState
    extends ConsumerState<_UnknownRouteRedirectScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final isRecovery = ref.read(passwordRecoveryModeProvider);
      final user = ref.read(authProvider);
      final callbackInfo = AuthCallbackInfo.fromUri(widget.uri);
      final callbackError = ref.read(authCallbackErrorProvider);

      if (isRecovery) {
        context.go('/reset-password');
      } else if (callbackInfo.hasAuthPayload || callbackError != null) {
        if (callbackInfo.errorMessage != null) {
          ref.read(authCallbackErrorProvider.notifier).state =
              callbackInfo.errorMessage;
        }
        final target = widget.uri.hasQuery
            ? '/auth/callback?${widget.uri.query}'
            : '/auth/callback';
        context.go(target);
      } else if (user != null) {
        context.go('/dashboard');
      } else {
        context.go('/landing');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0B1326) : AppTheme.backgroundColorLight,
      body: const Center(
        child: CircularProgressIndicator(color: AppTheme.primaryColor),
      ),
    );
  }
}
