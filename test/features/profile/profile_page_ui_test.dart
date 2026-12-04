import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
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

class _TestAuthNotifier extends AuthNotifier {
  final UserProfile _initialUser;

  _TestAuthNotifier(this._initialUser);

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

  Widget buildTestProfile({
    required UserProfile user,
    List<Event> events = const [],
    List<NotificationItem> notifications = const [],
    ThemeMode themeMode = ThemeMode.dark,
  }) {
    return ProviderScope(
      overrides: [
        authProvider.overrideWith(() => _TestAuthNotifier(user)),
        eventsStreamProvider.overrideWith((ref) async => events),
        allSetlistsProvider.overrideWith((ref) async => const <Setlist>[]),
        userNotificationsProvider.overrideWith((ref) async => notifications),
        gdriveUpdateServiceProvider.overrideWithValue(_StubGdriveUpdateService()),
        appUpdatePreferencesServiceProvider.overrideWithValue(_StubPreferencesService()),
        appInstallerChannelProvider.overrideWithValue(_StubInstallerChannel()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: const ProfilePage(),
      ),
    );
  }

  group('ProfilePage Personal Hub UI Tests', () {
    testWidgets('renders auto-synced schedule, to-do, reminders and toggleable KPI filters without manual Add Task or Add Reminder buttons', (tester) async {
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

      final upcomingEvent = Event(
        id: 'evt_sunday',
        title: 'Sunday Morning Worship',
        dateTime: DateTime.now().add(const Duration(days: 2)),
        startTime: '9:00 AM',
        endTime: '11:30 AM',
        location: 'Main Sanctuary',
        assignedMembers: {
          TeamRole.worshipLeader: [user],
        },
        worshipLeader: user,
      );

      await tester.pumpWidget(
        buildTestProfile(
          user: user,
          events: [upcomingEvent],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('My Profile'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
      expect(find.text('Pastor Alex'), findsOneWidget);
      expect(find.text('alex@church.org'), findsOneWidget);

      // No manual Add Task / Add Reminder buttons or redundant segmented bar
      expect(find.text('Add Task'), findsNothing);
      expect(find.text('Add Reminder'), findsNothing);
      expect(find.text('All'), findsNothing);

      // Auto-synced sections & Reminders -> Notifications action
      expect(find.text('My Schedule'), findsOneWidget);
      expect(find.text('Needs To Do'), findsOneWidget);
      expect(find.text('Reminders'), findsAtLeastNWidgets(1));
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Sunday Morning Worship'), findsWidgets);
      expect(find.text('CONFIRM AVAILABILITY'), findsOneWidget);
      expect(find.text('SETLIST NEEDED'), findsOneWidget);

      // Tapping a KPI tile filters to that section and shows inline 'Show all' reset
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Show all'), findsOneWidget);
      expect(find.text('My Schedule'), findsOneWidget);
      expect(find.text('Needs To Do'), findsNothing);

      // Tapping 'Show all' restores all sections
      await tester.tap(find.text('Show all'));
      await tester.pumpAndSettle();
      expect(find.text('Show all'), findsNothing);
      expect(find.text('Needs To Do'), findsOneWidget);

      // Tapping the active KPI tile again also resets the filter
      await tester.tap(find.text('To-Do'));
      await tester.pumpAndSettle();
      expect(find.text('My Schedule'), findsNothing);
      expect(find.text('Needs To Do'), findsOneWidget);

      await tester.tap(find.text('To-Do'));
      await tester.pumpAndSettle();
      expect(find.text('My Schedule'), findsOneWidget);
    });

    testWidgets('shows clean caught-up empty states without manual Add buttons when no events or reminders exist', (tester) async {
      final user = UserProfile(
        id: 'u_david',
        name: 'David Lee',
        email: 'david@church.org',
        roles: {TeamRole.drummer},
      );

      await tester.pumpWidget(buildTestProfile(user: user));
      await tester.pumpAndSettle();

      expect(find.text('All caught up!'), findsOneWidget);
      expect(find.text('No active reminders'), findsOneWidget);
      expect(find.text('Add Task'), findsNothing);
      expect(find.text('Add Personal Task'), findsNothing);
      expect(find.text('Add Reminder'), findsNothing);
    });
  });
}
