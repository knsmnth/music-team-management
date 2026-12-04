import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worship_management/core/router/app_router.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/theme/theme_mode_provider.dart';
import 'package:worship_management/features/app_update/data/services/android_app_installer_channel.dart';
import 'package:worship_management/features/app_update/data/services/app_update_preferences_service.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';
import 'package:worship_management/features/app_update/domain/providers/app_update_provider.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/notifications/domain/entities/notification_item.dart';
import 'package:worship_management/features/notifications/domain/providers/notification_providers.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/profile/presentation/pages/profile_page.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/setlists/data/repositories/setlist_repository_impl.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/settings/presentation/pages/settings_page.dart';

class _TestAuthNotifier extends AuthNotifier {
  final UserProfile _initialUser;
  int logoutCalls = 0;

  _TestAuthNotifier(this._initialUser);

  @override
  UserProfile? build() => _initialUser;

  @override
  Future<void> logout() async {
    logoutCalls++;
    state = null;
  }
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
  Future<bool> canRequestPackageInstalls() async => true;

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

  Widget buildTestSettings({
    required _TestAuthNotifier authNotifier,
  }) {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith(() => authNotifier),
        gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
        appUpdatePreferencesServiceProvider.overrideWithValue(_StubPreferencesService()),
        appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final mode = ref.watch(themeModeProvider);
          return MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: const SettingsPage(),
          );
        },
      ),
    );
  }

  group('SettingsPage Redesigned UI Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('renders grouped sections, Music Director controls, and live Theme Mode switcher without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final user = UserProfile(
        id: 'u_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {
          TeamRole.musicDirector,
          TeamRole.worshipLeader,
          TeamRole.acousticGuitarist,
        },
      );
      final authNotifier = _TestAuthNotifier(user);

      await tester.pumpWidget(buildTestSettings(authNotifier: authNotifier));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Pastor Alex'), findsOneWidget);
      expect(find.text('alex@church.org'), findsOneWidget);
      expect(find.text('APPEARANCE'), findsOneWidget);
      expect(find.text('Theme Mode'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // Tap Dark theme option and verify scaffold updates to dark canvas
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(SettingsPage));
      expect(Theme.of(context).brightness, equals(Brightness.dark));

      expect(find.text('MUSIC DIRECTOR CONTROLS'), findsOneWidget);
      expect(find.text('Assign Team Member Duties'), findsOneWidget);
      expect(find.text('Manage Available Team Roles'), findsOneWidget);
      expect(find.text('ACCOUNT & SECURITY'), findsOneWidget);
      expect(find.text('App Updates'), findsOneWidget);
    });

    testWidgets('Log Out opens confirmation dialog and only logs out on confirm', (tester) async {
      final user = UserProfile(
        id: 'u_member',
        name: 'David Lee',
        email: 'david@church.org',
        roles: {TeamRole.drummer},
      );
      final authNotifier = _TestAuthNotifier(user);

      await tester.pumpWidget(buildTestSettings(authNotifier: authNotifier));
      await tester.pumpAndSettle();

      // Non-director should not see Music Director Controls
      expect(find.text('MUSIC DIRECTOR CONTROLS'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Log Out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      expect(
        find.text('Are you sure you want to log out of your account?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(authNotifier.logoutCalls, equals(0));

      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Log Out'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(authNotifier.logoutCalls, equals(1));
    });

    testWidgets('tapping Settings icon on ProfilePage opens SettingsPage even with a stale hot-reloaded GoRouter', (tester) async {
      final user = UserProfile(
        id: 'u_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final authNotifier = _TestAuthNotifier(user);

      // Simulate a stale GoRouter from before /settings was registered (hot reload case)
      final staleRouter = GoRouter(
        initialLocation: '/profile',
        routes: [
          GoRoute(
            path: '/profile',
            builder: (_, __) => const ProfilePage(),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => authNotifier),
            eventsStreamProvider.overrideWith((ref) async => const <Event>[]),
            allSetlistsProvider.overrideWith((ref) async => const <Setlist>[]),
            userNotificationsProvider.overrideWith((ref) async => const <NotificationItem>[]),
            gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
            appUpdatePreferencesServiceProvider.overrideWithValue(_StubPreferencesService()),
            appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            routerConfig: staleRouter,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('Assign Team Member Duties'), findsOneWidget);
      expect(find.text('Account Information'), findsOneWidget);
      expect(find.text('App Updates'), findsOneWidget);
    });

    testWidgets('goRouterProvider resolves /settings directly when navigating from Profile', (tester) async {
      final user = UserProfile(
        id: 'u_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final authNotifier = _TestAuthNotifier(user);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => authNotifier),
            eventsStreamProvider.overrideWith((ref) async => const <Event>[]),
            allSetlistsProvider.overrideWith((ref) async => const <Setlist>[]),
            userNotificationsProvider.overrideWith((ref) async => const <NotificationItem>[]),
            gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
            appUpdatePreferencesServiceProvider.overrideWithValue(_StubPreferencesService()),
            appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              final router = ref.watch(goRouterProvider);
              return MaterialApp.router(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Profile tab and tap Settings gear icon
      await tester.tap(find.byIcon(Icons.person_outline_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Assign Team Member Duties'), findsOneWidget);
      expect(find.text('Manage Available Team Roles'), findsOneWidget);
      expect(find.text('Account Information'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
    });

    testWidgets('Edit Profile sheet exposes Change Photo with Gallery, Camera, Preset/URL, and Remove Photo options', (tester) async {
      const tinyPngBase64 =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
      final user = UserProfile(
        id: 'u_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
        profileImageUrl: tinyPngBase64,
      );
      final authNotifier = _TestAuthNotifier(user);

      await tester.pumpWidget(buildTestSettings(authNotifier: authNotifier));
      await tester.pumpAndSettle();

      // Tap the edit pencil icon on the top profile card
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Change Photo'), findsOneWidget);
      expect(find.text('Remove'), findsOneWidget);

      // Tap Change Photo to open the 4 photo source options
      await tester.tap(find.text('Change Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Update Profile Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Preset Avatar or Image URL'), findsOneWidget);
      expect(find.text('Remove Photo'), findsOneWidget);
    });
  });
}
