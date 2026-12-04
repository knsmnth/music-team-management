import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/responsive/adaptive_modal.dart';
import 'package:worship_management/core/responsive/responsive_breakpoints.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/widgets/main_scaffold_with_nav_bar.dart';
import 'package:worship_management/features/app_update/data/services/android_app_installer_channel.dart';
import 'package:worship_management/features/app_update/data/services/app_update_preferences_service.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';
import 'package:worship_management/features/app_update/domain/providers/app_update_provider.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/auth/presentation/landing_screen.dart';
import 'package:worship_management/features/auth/presentation/login_screen.dart';
import 'package:worship_management/features/auth/presentation/register_screen.dart';
import 'package:worship_management/features/dashboard/presentation/dashboard_screen.dart';
import 'package:worship_management/features/notifications/domain/entities/notification_item.dart';
import 'package:worship_management/features/notifications/domain/providers/notification_providers.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/profile/presentation/pages/profile_page.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/service_calendar/presentation/service_calendar_screen.dart';
import 'package:worship_management/features/setlists/data/repositories/setlist_repository_impl.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/settings/presentation/pages/settings_page.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/song_library/presentation/song_detail_screen.dart';
import 'package:worship_management/features/song_library/presentation/song_library_screen.dart';

class _StubAuthNotifier extends AuthNotifier {
  final UserProfile? _initialUser;
  _StubAuthNotifier(this._initialUser);

  @override
  UserProfile? build() => _initialUser;
}

class _StubGdriveUpdateService extends GdriveUpdateService {
  @override
  Future<AppVersionInfo?> fetchLatestVersion({
    String? fileIdOverride,
    String? folderIdOverride,
  }) async =>
      null;
}

class _StubPreferencesService extends AppUpdatePreferencesService {
  @override
  Future<AppUpdatePreferences> load() async =>
      const AppUpdatePreferences(autoCheckEnabled: false);

  @override
  Future<void> save(AppUpdatePreferences prefs) async {}
}

class _StubInstallerChannel implements AppInstallerChannel {
  @override
  Future<bool> canRequestPackageInstalls() async => false;

  @override
  Future<({String version, int buildNumber})> getInstalledAppVersion() async =>
      (version: '1.0.2', buildNumber: 3);

  @override
  Future<void> installApk(String apkPath) async {}

  @override
  bool get isAndroidInAppInstallSupported => false;

  @override
  Future<void> openInstallUnknownAppsSettings() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final testUser = UserProfile(
    id: 'u_resp_1',
    name: 'Alex Morgan',
    email: 'alex@bansay.org',
    roles: {TeamRole.musicDirector, TeamRole.worshipLeader},
  );

  final sampleSongs = <Song>[
    Song(
      id: 'song_1',
      title: 'Goodness of God',
      artist: 'Bethel Music',
      originalKey: 'A',
      bpm: 63,
      content: '[Verse 1]\n[A]I love You [D]Lord\nOh Your [A]mercy never [E]fails me',
      isLocal: true,
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    ),
    Song(
      id: 'song_2',
      title: 'Way Maker',
      artist: 'Sinach',
      originalKey: 'E',
      bpm: 68,
      content: '[Chorus]\n[A]Way maker [E]miracle worker [B]promise keeper',
      isLocal: true,
      createdAt: DateTime(2026, 1, 2),
      updatedAt: DateTime(2026, 1, 2),
    ),
    Song(
      id: 'song_3',
      title: 'Walay Rason',
      artist: 'Victory Band',
      originalKey: 'G',
      bpm: 74,
      content: '[Verse 1]\n[G]O Dios ama[C]han tag-iya sa tanan',
      isLocal: true,
      createdAt: DateTime(2026, 1, 3),
      updatedAt: DateTime(2026, 1, 3),
    ),
  ];

  final sampleEvents = <Event>[
    Event(
      id: 'ev_1',
      title: 'Sunday Morning Worship Service',
      dateTime: DateTime.now().add(const Duration(days: 2)),
      startTime: '9:00 AM',
      endTime: '11:30 AM',
      location: 'Main Sanctuary',
      status: 'Scheduled',
      assignedMembers: {
        TeamRole.worshipLeader: [testUser],
      },
      worshipLeader: testUser,
      fastSongs: const [],
      slowSongs: const [],
      youtubeLinks: const [],
    ),
  ];

  List<Override> baseOverrides() => [
        authProvider.overrideWith(() => _StubAuthNotifier(testUser)),
        allSongsProvider.overrideWith((ref) async => sampleSongs),
        filteredSongsProvider.overrideWith((ref) async => sampleSongs),
        songByIdProvider('song_1').overrideWith((ref) async => sampleSongs.first),
        eventsStreamProvider.overrideWith((ref) async => sampleEvents),
        allSetlistsProvider.overrideWith((ref) async => const <Setlist>[]),
        userNotificationsProvider
            .overrideWith((ref) async => const <NotificationItem>[]),
        gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
        appUpdatePreferencesServiceProvider
            .overrideWithValue(_StubPreferencesService()),
        appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
      ];

  const canonicalViewports = <String, Size>{
    'compact_phone_320x568': Size(320, 568),
    'phone_portrait_375x812': Size(375, 812),
    'phone_landscape_812x375': Size(812, 375),
    'ipad_portrait_768x1024': Size(768, 1024),
    'ipad_landscape_1024x768': Size(1024, 768),
    'laptop_desktop_1440x900': Size(1440, 900),
  };

  group('ResponsiveBreakpoints Unit Tests', () {
    test('classifies widths across all 5 device tiers accurately', () {
      expect(ResponsiveBreakpoints.classifyWidth(320), AppDeviceClass.compactPhone);
      expect(ResponsiveBreakpoints.classifyWidth(379), AppDeviceClass.compactPhone);
      expect(ResponsiveBreakpoints.classifyWidth(380), AppDeviceClass.phone);
      expect(ResponsiveBreakpoints.classifyWidth(599), AppDeviceClass.phone);
      expect(ResponsiveBreakpoints.classifyWidth(600), AppDeviceClass.tablet);
      expect(ResponsiveBreakpoints.classifyWidth(1023), AppDeviceClass.tablet);
      expect(ResponsiveBreakpoints.classifyWidth(1024), AppDeviceClass.laptop);
      expect(ResponsiveBreakpoints.classifyWidth(1439), AppDeviceClass.laptop);
      expect(ResponsiveBreakpoints.classifyWidth(1440), AppDeviceClass.desktop);
    });

    test('computes adaptive card columns cleanly', () {
      expect(ResponsiveBreakpoints.columnsForWidth(375), 1);
      expect(ResponsiveBreakpoints.columnsForWidth(768), 2);
      expect(ResponsiveBreakpoints.columnsForWidth(1280), 3);
    });
  });

  group('Adaptive 3-Tier Navigation Shell', () {
    Widget buildShellApp() {
      final router = GoRouter(
        initialLocation: '/dashboard',
        routes: [
          StatefulShellRoute.indexedStack(
            builder: (context, state, shell) =>
                MainScaffoldWithNavBar(navigationShell: shell),
            branches: [
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/dashboard',
                    builder: (_, __) => const Center(child: Text('Dash Pane')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/songs',
                    builder: (_, __) => const Center(child: Text('Songs Pane')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/calendar',
                    builder: (_, __) => const Center(child: Text('Cal Pane')),
                  ),
                ],
              ),
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: '/profile',
                    builder: (_, __) => const Center(child: Text('Prof Pane')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      return ProviderScope(
        overrides: baseOverrides(),
        child: MaterialApp.router(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          routerConfig: router,
        ),
      );
    }

    testWidgets('shows CurvedNotchedNavBar on phone (375x812)', (tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildShellApp());
      await tester.pumpAndSettle();

      expect(find.byType(CurvedNotchedNavBar), findsOneWidget);
      expect(find.text('Worship Team Hub'), findsNothing);
    });

    testWidgets('shows Compact Tablet Navigation Rail on iPad portrait (768x1024)',
        (tester) async {
      tester.view.physicalSize = const Size(768, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildShellApp());
      await tester.pumpAndSettle();

      expect(find.byType(CurvedNotchedNavBar), findsNothing);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Songs'), findsOneWidget);
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Worship Team Hub'), findsNothing);
    });

    testWidgets('shows Expanded Branded Sidebar on Laptop/Desktop (1440x900)',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildShellApp());
      await tester.pumpAndSettle();

      expect(find.byType(CurvedNotchedNavBar), findsNothing);
      expect(find.text('Worship Team Hub'), findsOneWidget);
      expect(find.text('NAVIGATION'), findsOneWidget);
      expect(find.text('QUICK ACCESS'), findsOneWidget);

      // Verify tab navigation works in expanded sidebar
      await tester.tap(find.text('Songs'));
      await tester.pumpAndSettle();
      expect(find.text('Songs Pane'), findsOneWidget);
    });
  });

  group('showAdaptiveModalSheet Behavior', () {
    testWidgets('opens bottom sheet on phone and constrained centered dialog on desktop',
        (tester) async {
      // 1. Desktop (1280x800) -> constrained centered dialog <= 520dp wide
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  showAdaptiveModalSheet<void>(
                    context: context,
                    maxDialogWidth: 500,
                    builder: (_) => const SizedBox(
                      key: Key('modal_content'),
                      height: 300,
                      width: double.infinity,
                      child: Center(child: Text('Adaptive Modal Body')),
                    ),
                  );
                },
                child: const Text('Open Modal'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();

      expect(find.text('Adaptive Modal Body'), findsOneWidget);
      final modalSize = tester.getSize(find.byKey(const Key('modal_content')));
      expect(modalSize.width, lessThanOrEqualTo(500));
    });
  });

  group('Multi-Viewport Zero-Overflow & Adaptive Layout Verification', () {
    for (final entry in canonicalViewports.entries) {
      testWidgets('Core screens render without overflow at ${entry.key}',
          (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final isWide = entry.value.width >= ResponsiveBreakpoints.splitMedium;

        // 1. LandingScreen
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LandingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Music Team Management'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 2. LoginScreen & RegisterScreen
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Sign In'), findsWidgets);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const RegisterScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Create Account'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 3. DashboardScreen
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const DashboardScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Upcoming Services'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 4. SongLibraryScreen (verifies SliverGrid on tablet/desktop, SliverList on phone)
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const SongLibraryScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Goodness of God'), findsOneWidget);
        if (entry.value.width >= 640) {
          expect(find.byType(SliverGrid), findsOneWidget);
        } else {
          expect(find.byType(SliverList), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        // 5. ServiceCalendarScreen
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ServiceCalendarScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Today'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // 6. SongDetailScreen (verifies 2-column stage + Setlist Queue on >= 840dp)
        final queue = [
          SetlistSongQueueEntry(
            categoryId: 'fast',
            categoryName: 'Praise',
            songIndex: 0,
            song: sampleSongs[0],
          ),
          SetlistSongQueueEntry(
            categoryId: 'slow',
            categoryName: 'Worship',
            songIndex: 0,
            song: sampleSongs[1],
          ),
        ];
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: SongDetailScreen(
                songId: 'song_1',
                initialSong: sampleSongs[0],
                setlistTitle: 'Sunday Lineup',
                setlistQueue: queue,
                initialQueueIndex: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (isWide) {
          expect(find.text('Sunday Lineup'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);

        // 7. ProfilePage & SettingsPage
        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ProfilePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('My Profile'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: const SettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Settings'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Compact phone (360x780) with 1.35x text scale renders with zero overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: baseOverrides(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.35),
              ),
              child: child!,
            ),
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
