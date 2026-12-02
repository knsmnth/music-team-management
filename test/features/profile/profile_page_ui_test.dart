import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/app_update/data/services/android_app_installer_channel.dart';
import 'package:worship_management/features/app_update/data/services/app_update_preferences_service.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';
import 'package:worship_management/features/app_update/domain/providers/app_update_provider.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/profile/presentation/pages/profile_page.dart';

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
      (version: '1.0.0', buildNumber: 1);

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

  Widget buildTestProfile({
    required _TestAuthNotifier authNotifier,
  }) {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith(() => authNotifier),
        gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
        appUpdatePreferencesServiceProvider.overrideWithValue(_StubPreferencesService()),
        appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
      ],
      child: const MaterialApp(
        home: ProfilePage(),
      ),
    );
  }

  group('ProfilePage Redesigned UI Tests', () {
    testWidgets('renders compact horizontal header, role pills, and concise settings rows without overflow', (tester) async {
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

      await tester.pumpWidget(buildTestProfile(authNotifier: authNotifier));
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.text('Pastor Alex'), findsOneWidget);
      expect(find.text('alex@church.org'), findsOneWidget);
      expect(find.text('Music Director'), findsOneWidget);
      expect(find.text('Worship Leader'), findsOneWidget);
      expect(find.text('Acoustic Guitarist'), findsOneWidget);

      expect(find.text('Music Director Controls'), findsOneWidget);
      expect(find.text('Assign Team Member Duties'), findsOneWidget);
      expect(find.text('Manage Available Team Roles'), findsOneWidget);
      expect(find.text('Account Settings'), findsOneWidget);
      expect(find.text('Send feedback or bug report'), findsOneWidget);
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

      await tester.pumpWidget(buildTestProfile(authNotifier: authNotifier));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Log Out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      expect(find.text('Are you sure you want to log out of your account?'), findsOneWidget);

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
  });
}
