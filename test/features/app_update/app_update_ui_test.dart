import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/app_update/data/services/android_app_installer_channel.dart';
import 'package:worship_management/features/app_update/data/services/app_update_preferences_service.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';
import 'package:worship_management/features/app_update/domain/providers/app_update_provider.dart';
import 'package:worship_management/features/app_update/presentation/widgets/update_available_dialog.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/settings/presentation/pages/settings_page.dart';

class _FakeGdriveUpdateService extends GdriveUpdateService {
  AppVersionInfo? nextVersion;
  bool returnNullForEmptyFolder = false;
  Object? errorToThrow;
  String? fakeApkPath;

  @override
  Future<AppVersionInfo?> fetchLatestVersion({
    String? fileIdOverride,
    String? folderIdOverride,
  }) async {
    if (errorToThrow != null) throw errorToThrow!;
    if (returnNullForEmptyFolder) return null;
    return nextVersion ??
        const AppVersionInfo(
          version: '1.0.0',
          buildNumber: 1,
          apkFileId: 'apk_1',
        );
  }

  @override
  Future<String> downloadApk(
    AppVersionInfo versionInfo, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
    Object? targetDirectory,
  }) async {
    onProgress(512, 1024);
    onProgress(1024, 1024);
    if (fakeApkPath != null) return fakeApkPath!;
    final dir = await Directory.systemTemp.createTemp('fake_apk_');
    final file = File('${dir.path}/test.apk');
    await file.writeAsBytes([0x50, 0x4B, 0x03, 0x04]);
    fakeApkPath = file.path;
    return file.path;
  }
}

class _FakePreferencesService extends AppUpdatePreferencesService {
  AppUpdatePreferences stored = const AppUpdatePreferences(autoCheckEnabled: true);

  @override
  Future<AppUpdatePreferences> load() async => stored;

  @override
  Future<void> save(AppUpdatePreferences prefs) async {
    stored = prefs;
  }
}

class _FakeInstallerChannel implements AppInstallerChannel {
  @override
  bool isAndroidInAppInstallSupported = true;

  String installedVersion = '1.0.0';
  int installedBuildNumber = 1;
  bool allowPackageInstalls = true;
  final List<String> installedPaths = [];
  bool openedSettings = false;

  @override
  Future<({String version, int buildNumber})> getInstalledAppVersion() async {
    return (version: installedVersion, buildNumber: installedBuildNumber);
  }

  @override
  Future<bool> canRequestPackageInstalls() async => allowPackageInstalls;

  @override
  Future<void> openInstallUnknownAppsSettings() async {
    openedSettings = true;
  }

  @override
  Future<void> installApk(String filePath) async {
    installedPaths.add(filePath);
  }
}

class _FakeAuthNotifier extends AuthNotifier {
  final UserProfile _user;
  _FakeAuthNotifier(this._user);

  @override
  UserProfile? build() => _user;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('AppUpdateNotifier & Settings UI Tests', () {
    test('detects update, handles Android install permission, and launches APK installer', () async {
      final fakeService = _FakeGdriveUpdateService()
        ..nextVersion = const AppVersionInfo(
          version: '1.0.1',
          buildNumber: 2,
          apkFileId: 'apk_2',
          releaseNotes: '- Faster sync',
        );
      final fakePrefs = _FakePreferencesService();
      final fakeInstaller = _FakeInstallerChannel()..allowPackageInstalls = false;

      final container = ProviderContainer(
        overrides: [
          gdriveUpdateServiceProvider.overrideWithValue(fakeService),
          appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
          appInstallerChannelProvider.overrideWithValue(fakeInstaller),
        ],
      );
      addTearDown(() async {
        if (fakeService.fakeApkPath != null) {
          final f = File(fakeService.fakeApkPath!);
          if (await f.parent.exists()) await f.parent.delete(recursive: true);
        }
        container.dispose();
      });

      final notifier = container.read(appUpdateProvider.notifier);
      await notifier.checkForUpdates();

      var state = container.read(appUpdateProvider);
      expect(state.status, AppUpdateStatus.updateAvailable);
      expect(state.hasAvailableUpdate, isTrue);

      await notifier.downloadAndInstallUpdate();
      state = container.read(appUpdateProvider);
      expect(state.status, AppUpdateStatus.awaitingPermission);
      expect(fakeInstaller.installedPaths, isEmpty);

      fakeInstaller.allowPackageInstalls = true;
      await notifier.retryInstallAfterPermission();
      state = container.read(appUpdateProvider);
      expect(state.status, AppUpdateStatus.readyToInstall);
      expect(fakeInstaller.installedPaths, hasLength(1));
    });

    test('setAutoCheckEnabled persists preference', () async {
      final fakePrefs = _FakePreferencesService();
      final container = ProviderContainer(
        overrides: [
          appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
          appInstallerChannelProvider.overrideWithValue(_FakeInstallerChannel()),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appUpdateProvider.notifier).setAutoCheckEnabled(false);
      expect(container.read(appUpdateProvider).autoCheckEnabled, isFalse);
      expect(fakePrefs.stored.autoCheckEnabled, isFalse);
    });

    testWidgets('AppUpdatesSettingsCard renders inside ProfilePage and triggers update check', (tester) async {
      final fakeService = _FakeGdriveUpdateService()
        ..nextVersion = const AppVersionInfo(
          version: '1.1.0',
          buildNumber: 5,
          apkFileId: 'apk_5',
          releaseNotes: '- New worship chord tools',
        );
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: false);
      final fakeInstaller = _FakeInstallerChannel();

      final testUser = UserProfile(
        id: 'user-1',
        name: 'Test Leader',
        email: 'leader@church.org',
        roles: {TeamRole.worshipLeader},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier(testUser)),
            gdriveUpdateServiceProvider.overrideWithValue(fakeService),
            appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
            appInstallerChannelProvider.overrideWithValue(fakeInstaller),
          ],
          child: const MaterialApp(
            home: SettingsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('App Updates'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('App Updates'), findsOneWidget);
      expect(find.text('Version 1.0.0 (Build 1)'), findsOneWidget);
      expect(find.text('Auto-check for updates'), findsOneWidget);
      expect(find.text('Check for Updates'), findsOneWidget);

      await tester.ensureVisible(find.text('Check for Updates'));
      await tester.tap(find.text('Check for Updates'));
      await tester.pumpAndSettle();

      expect(find.text('NEW'), findsOneWidget);
      expect(find.text('New Version Ready: v1.1.0 (Build 5)'), findsOneWidget);
      expect(find.text('Update to v1.1.0'), findsOneWidget);
    });

    testWidgets('AppUpdatesSettingsCard auto-detects update on launch when enabled', (tester) async {
      final fakeService = _FakeGdriveUpdateService()
        ..nextVersion = const AppVersionInfo(
          version: '1.1.0',
          buildNumber: 5,
          apkFileId: 'apk_5',
          releaseNotes: '- Auto-detected release',
        );
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: true);
      final fakeInstaller = _FakeInstallerChannel();

      final testUser = UserProfile(
        id: 'user-1',
        name: 'Test Leader',
        email: 'leader@church.org',
        roles: {TeamRole.worshipLeader},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier(testUser)),
            gdriveUpdateServiceProvider.overrideWithValue(fakeService),
            appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
            appInstallerChannelProvider.overrideWithValue(fakeInstaller),
          ],
          child: const MaterialApp(
            home: SettingsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Update to v1.1.0'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('NEW'), findsOneWidget);
      expect(find.text('New Version Ready: v1.1.0 (Build 5)'), findsOneWidget);
      expect(find.text('Update to v1.1.0'), findsOneWidget);
    });

    testWidgets('UpdateAvailableDialog hides Later when forceUpdate is true', (tester) async {
      final fakeService = _FakeGdriveUpdateService()
        ..nextVersion = const AppVersionInfo(
          version: '2.0.0',
          buildNumber: 10,
          apkFileId: 'apk_10',
          releaseNotes: '- Critical security update',
          forceUpdate: true,
        );
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: false);
      final fakeInstaller = _FakeInstallerChannel();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gdriveUpdateServiceProvider.overrideWithValue(fakeService),
            appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
            appInstallerChannelProvider.overrideWithValue(fakeInstaller),
          ],
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, _) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () async {
                        await ref.read(appUpdateProvider.notifier).checkForUpdates();
                        if (context.mounted) {
                          await UpdateAvailableDialog.show(context);
                        }
                      },
                      child: const Text('Trigger'),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pumpAndSettle();

      expect(find.text('Required Update'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Later'), findsNothing);
    });

    test('empty Drive folder resolves cleanly as upToDate', () async {
      final fakeService = _FakeGdriveUpdateService()..returnNullForEmptyFolder = true;
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: false);
      final fakeInstaller = _FakeInstallerChannel();

      final container = ProviderContainer(
        overrides: [
          gdriveUpdateServiceProvider.overrideWithValue(fakeService),
          appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
          appInstallerChannelProvider.overrideWithValue(fakeInstaller),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appUpdateProvider.notifier).checkForUpdates();
      final state = container.read(appUpdateProvider);

      expect(state.status, AppUpdateStatus.upToDate);
      expect(state.hasAvailableUpdate, isFalse);
      expect(state.latestVersion, isNull);
    });

    test('skips Google Drive APK check on non-Android platforms (iOS/Web)', () async {
      final fakeService = _FakeGdriveUpdateService()
        ..errorToThrow = StateError('Should not query Google Drive on iOS/Web');
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: true);
      final fakeInstaller = _FakeInstallerChannel()
        ..isAndroidInAppInstallSupported = false
        ..installedVersion = '1.0.1'
        ..installedBuildNumber = 2;

      final container = ProviderContainer(
        overrides: [
          gdriveUpdateServiceProvider.overrideWithValue(fakeService),
          appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
          appInstallerChannelProvider.overrideWithValue(fakeInstaller),
        ],
      );
      addTearDown(container.dispose);

      await container.read(appUpdateProvider.notifier).initializeAndAutoCheck();
      final state = container.read(appUpdateProvider);

      expect(state.status, AppUpdateStatus.idle);
      expect(state.installedVersion, '1.0.1');
      expect(state.installedBuildNumber, 2);
      expect(state.shouldShowStartupPrompt, isFalse);
    });

    testWidgets('AppUpdatesSettingsCard shows version-only card on iOS/Web', (tester) async {
      final fakePrefs = _FakePreferencesService()
        ..stored = const AppUpdatePreferences(autoCheckEnabled: true);
      final fakeInstaller = _FakeInstallerChannel()
        ..isAndroidInAppInstallSupported = false
        ..installedVersion = '1.0.1'
        ..installedBuildNumber = 2;

      final testUser = UserProfile(
        id: 'user-ios',
        name: 'iOS Member',
        email: 'ios@church.org',
        roles: {TeamRole.singer},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _FakeAuthNotifier(testUser)),
            appUpdatePreferencesServiceProvider.overrideWithValue(fakePrefs),
            appInstallerChannelProvider.overrideWithValue(fakeInstaller),
          ],
          child: const MaterialApp(
            home: SettingsPage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('App Updates'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(find.text('Version 1.0.1 (Build 2)'), findsOneWidget);
      expect(find.text('Managed via TestFlight / App Store'), findsOneWidget);
      expect(find.text('Check for Updates'), findsNothing);
      expect(find.text('Auto-check for updates'), findsNothing);
    });
  });
}
