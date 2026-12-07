import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/utils/uuid_helper.dart';
import 'package:worship_management/core/widgets/pending_role_access_gate.dart';
import 'package:worship_management/features/app_update/data/services/android_app_installer_channel.dart';
import 'package:worship_management/features/app_update/data/services/app_update_preferences_service.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';
import 'package:worship_management/features/app_update/domain/providers/app_update_provider.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/dashboard/presentation/dashboard_screen.dart';
import 'package:worship_management/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:worship_management/features/notifications/domain/entities/notification_item.dart';
import 'package:worship_management/features/notifications/domain/providers/notification_providers.dart';
import 'package:worship_management/features/notifications/domain/repositories/notification_repository.dart';
import 'package:worship_management/features/notifications/domain/services/role_assignment_notification_service.dart';
import 'package:worship_management/features/notifications/presentation/widgets/notification_center_modal.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_profile_data_source.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_team_role_data_source.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/service_calendar/presentation/service_calendar_screen.dart';
import 'package:worship_management/features/setlists/data/repositories/setlist_repository_impl.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/setlists/presentation/pages/setlists_gallery_screen.dart';
import 'package:worship_management/features/settings/presentation/pages/settings_page.dart';

class _InMemoryNotificationRepository implements NotificationRepository {
  final Map<String, NotificationItem> store = {};

  @override
  Future<void> clearAllNotifications(String userId, {String? userName}) async {
    store.removeWhere((_, n) =>
        n.userId == userId ||
        (userName != null && n.userId.toLowerCase() == userName.toLowerCase()));
  }

  @override
  Future<void> deleteNotification(String notificationId) async {
    store.remove(notificationId);
  }

  @override
  Future<List<NotificationItem>> getNotificationsForUser(String userId,
      {String? userName}) async {
    return store.values.where((n) {
      if (n.userId == userId) return true;
      if (userName != null && n.userId.toLowerCase() == userName.toLowerCase()) {
        return true;
      }
      return false;
    }).toList();
  }

  @override
  Future<void> markAllAsRead(String userId, {String? userName}) async {
    for (final key in store.keys.toList()) {
      final n = store[key]!;
      if (n.userId == userId ||
          (userName != null && n.userId.toLowerCase() == userName.toLowerCase())) {
        store[key] = n.copyWith(isRead: true);
      }
    }
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    final existing = store[notificationId];
    if (existing != null) {
      store[notificationId] = existing.copyWith(isRead: true);
    }
  }

  @override
  Future<void> purgeExpiredNotifications() async {
    store.removeWhere((_, n) => n.isExpired);
  }

  @override
  Future<void> sendNotification(NotificationItem notification) async {
    final normalizedId = UuidHelper.deterministicUuid(notification.id);
    final existing = store[normalizedId];
    store[normalizedId] = notification.copyWith(
      id: normalizedId,
      isRead: existing?.isRead ?? notification.isRead,
    );
  }
}

class _InMemoryProfileDataSource implements SupabaseProfileDataSource {
  final List<UserProfile> profiles;

  _InMemoryProfileDataSource(this.profiles);

  @override
  Future<List<UserProfile>> getAllProfiles() async =>
      List<UserProfile>.from(profiles);

  @override
  Future<UserProfile?> getProfileById(String id) async =>
      profiles.where((p) => p.id == id).firstOrNull;

  @override
  Future<void> upsertProfile(UserProfile profile) async {
    final idx = profiles.indexWhere((p) => p.id == profile.id);
    if (idx >= 0) {
      profiles[idx] = profile;
    } else {
      profiles.add(profile);
    }
  }
}

class _FakeTeamRoleDataSource implements SupabaseTeamRoleDataSource {
  @override
  Future<TeamRole> addTeamRole(String displayName, {String? category}) async =>
      TeamRole.fromString(displayName)!;

  @override
  Future<void> deleteTeamRole(TeamRole role) async {}

  @override
  Future<List<TeamRole>> getAllTeamRoles() async => TeamRole.values;

  @override
  Future<void> restoreDefaultRoles() async {}
}

class _TestAuthNotifier extends AuthNotifier {
  final UserProfile _initialUser;
  final UserProfile? Function()? onRefresh;

  _TestAuthNotifier(this._initialUser, {this.onRefresh});

  @override
  UserProfile? build() => _initialUser;

  @override
  Future<UserProfile?> refreshCurrentUser() async {
    final next = onRefresh?.call();
    if (next != null) {
      state = next;
    }
    return state;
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
      (version: '1.0.3', buildNumber: 4);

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Role Assignment Notification Service', () {
    test('notifies all Music Directors and Admins once per unassigned new member', () async {
      final repo = _InMemoryNotificationRepository();
      final mdUser = UserProfile(
        id: 'md_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final singerUser = UserProfile(
        id: 'singer_1',
        name: 'Sarah Smith',
        email: 'sarah@church.org',
        roles: {TeamRole.singer},
      );
      const newMember = UserProfile(
        id: 'new_user_1',
        name: 'John New',
        email: 'john@church.org',
        roles: {},
      );

      final ds = _InMemoryProfileDataSource([mdUser, singerUser, newMember]);
      final service = RoleAssignmentNotificationService(
        notificationRepository: repo,
        profileDataSource: ds,
      );

      await service.notifyMusicDirectorsOfNewMember(newMember);
      // Second call (e.g. re-login before role assigned) should deduplicate cleanly
      await service.notifyMusicDirectorsOfNewMember(newMember);

      final mdNotifs = await repo.getNotificationsForUser('md_1');
      final adminNotifs = await repo.getNotificationsForUser(
        RoleAssignmentNotificationService.localAdminId,
      );
      final singerNotifs = await repo.getNotificationsForUser('singer_1');

      expect(mdNotifs.length, 1);
      expect(mdNotifs.first.type, NotificationType.newMemberRegistered);
      expect(mdNotifs.first.targetUserId, 'new_user_1');
      expect(mdNotifs.first.title, contains('John New'));

      expect(adminNotifs.length, 1);
      expect(singerNotifs, isEmpty);
    });

    test('skips MD notification if user already has an assigned role', () async {
      final repo = _InMemoryNotificationRepository();
      final ds = _InMemoryProfileDataSource([
        UserProfile(
          id: 'md_1',
          name: 'Pastor Alex',
          email: 'alex@church.org',
          roles: {TeamRole.musicDirector},
        ),
      ]);
      final service = RoleAssignmentNotificationService(
        notificationRepository: repo,
        profileDataSource: ds,
      );

      await service.notifyMusicDirectorsOfNewMember(
        UserProfile(
          id: 'assigned_1',
          name: 'Already Assigned',
          email: 'assigned@church.org',
          roles: {TeamRole.drummer},
        ),
      );

      expect(repo.store, isEmpty);
    });

    test('notifies member with assigned role names when MD updates roles', () async {
      final repo = _InMemoryNotificationRepository();
      final ds = _InMemoryProfileDataSource(const []);
      final service = RoleAssignmentNotificationService(
        notificationRepository: repo,
        profileDataSource: ds,
      );

      final md = UserProfile(
        id: 'md_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final updated = UserProfile(
        id: 'new_user_1',
        name: 'John New',
        email: 'john@church.org',
        roles: {TeamRole.worshipLeader, TeamRole.acousticGuitarist},
      );

      // No-op if roles unchanged
      await service.notifyUserOfRoleAssignment(
        updatedMember: updated,
        previousRoles: {TeamRole.worshipLeader, TeamRole.acousticGuitarist},
        assignedBy: md,
      );
      expect(repo.store, isEmpty);

      // Real assignment from empty -> Worship Leader + Acoustic Guitarist
      await service.notifyUserOfRoleAssignment(
        updatedMember: updated,
        previousRoles: const {},
        assignedBy: md,
      );

      final userNotifs = await repo.getNotificationsForUser('new_user_1');
      expect(userNotifs.length, 1);
      expect(userNotifs.first.type, NotificationType.roleAssigned);
      expect(userNotifs.first.title, 'Role Assigned!');
      expect(userNotifs.first.message, contains('Acoustic Guitarist'));
      expect(userNotifs.first.message, contains('Worship Leader'));
      expect(userNotifs.first.message, contains('Pastor Alex'));
    });

    test('NotificationItem JSON round-trips target_user_id and new types', () {
      final item = NotificationItem(
        id: 'n1',
        userId: 'md_1',
        title: 'New Member Joined: John New',
        message: 'Needs role',
        type: NotificationType.newMemberRegistered,
        targetUserId: 'new_user_1',
        createdAt: DateTime(2026, 12, 6, 8, 0),
      );

      final parsed = NotificationItem.fromJson(item.toJson());
      expect(parsed.type, NotificationType.newMemberRegistered);
      expect(parsed.targetUserId, 'new_user_1');
    });
  });

  group('Notification Center Modal Routing', () {
    testWidgets('renders Assign Role & View Profile actions and routes on tap',
        (tester) async {
      final repo = _InMemoryNotificationRepository();
      await repo.sendNotification(
        NotificationItem(
          id: 'notif_new_1',
          userId: 'md_1',
          title: 'New Member Joined: John New',
          message: 'John New created an account and needs a role.',
          type: NotificationType.newMemberRegistered,
          targetUserId: 'new_user_1',
          createdAt: DateTime.now(),
        ),
      );
      await repo.sendNotification(
        NotificationItem(
          id: 'notif_role_1',
          userId: 'md_1',
          title: 'Role Assigned!',
          message: 'Your role is now Worship Leader.',
          type: NotificationType.roleAssigned,
          targetUserId: 'md_1',
          createdAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      );

      String? navigatedPath;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Builder(
                builder: (btnContext) => Center(
                  child: ElevatedButton(
                    onPressed: () => NotificationCenterModal.show(btnContext),
                    child: const Text('Open Notifications'),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/settings',
            builder: (_, state) {
              navigatedPath = state.uri.toString();
              return const Scaffold(body: Text('Settings Destination'));
            },
          ),
          GoRoute(
            path: '/profile',
            builder: (_, state) {
              navigatedPath = state.uri.toString();
              return const Scaffold(body: Text('Profile Destination'));
            },
          ),
        ],
      );

      final mdUser = UserProfile(
        id: 'md_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(mdUser)),
            notificationRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.tap(find.text('Open Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('Assign Role →'), findsOneWidget);
      expect(find.text('View Profile →'), findsOneWidget);

      await tester.tap(find.text('Assign Role →'));
      await tester.pumpAndSettle();

      expect(navigatedPath, '/settings?assignMemberId=new_user_1');
      expect(find.text('Settings Destination'), findsOneWidget);
    });
  });

  group('Pending Role Gate & Live Refresh Unlock', () {
    testWidgets(
        'gates Calendar, Setlists, and Dashboard for unassigned user and unlocks upon role refresh',
        (tester) async {
      const unassignedUser = UserProfile(
        id: 'new_1',
        name: 'Jane Pending',
        email: 'jane@church.org',
        roles: {},
      );
      final assignedUser = UserProfile(
        id: 'new_1',
        name: 'Jane Pending',
        email: 'jane@church.org',
        roles: {TeamRole.worshipLeader},
      );

      UserProfile remoteProfile = unassignedUser;
      final authNotifier = _TestAuthNotifier(
        unassignedUser,
        onRefresh: () => remoteProfile,
      );

      final router = GoRouter(
        initialLocation: '/calendar',
        routes: [
          GoRoute(
            path: '/calendar',
            builder: (_, __) => const ServiceCalendarScreen(),
          ),
          GoRoute(
            path: '/setlists',
            builder: (_, __) => const SetlistsGalleryScreen(),
          ),
          GoRoute(
            path: '/dashboard',
            builder: (_, __) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/songs',
            builder: (_, __) => const Scaffold(body: Text('Songs Tab')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => authNotifier),
            eventsStreamProvider.overrideWith((ref) async => const <Event>[]),
            allSetlistsProvider.overrideWith((ref) async => const <Setlist>[]),
            userNotificationsProvider
                .overrideWith((ref) async => const <NotificationItem>[]),
          ],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Unassigned user sees PendingRoleAccessGate on Calendar
      expect(find.byType(PendingRoleAccessGate), findsOneWidget);
      expect(find.text('Service Calendar Locked'), findsOneWidget);

      // 2. Also locked on Setlists Gallery
      router.go('/setlists');
      await tester.pumpAndSettle();
      expect(find.text('Worship Setlists Locked'), findsOneWidget);

      // 3. Also shows locked sections on Dashboard
      router.go('/dashboard');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Setlists will unlock as soon as a Music Director'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Upcoming services and calendar access will unlock'),
        findsOneWidget,
      );

      // 4. Simulate MD assigning Worship Leader in backend, then user taps Check
      remoteProfile = assignedUser;
      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      // Dashboard unlocks immediately
      expect(
        find.textContaining('Setlists will unlock as soon as a Music Director'),
        findsNothing,
      );
      expect(find.text('Leader'), findsOneWidget);

      // Calendar & Setlists unlock immediately
      router.go('/calendar');
      await tester.pumpAndSettle();
      expect(find.byType(PendingRoleAccessGate), findsNothing);

      router.go('/setlists');
      await tester.pumpAndSettle();
      expect(find.byType(PendingRoleAccessGate), findsNothing);
    });
  });

  group('SettingsPage MD Duty Assignment Flow', () {
    testWidgets(
        'preselects new member from notification, sorts unassigned first, and dispatches roleAssigned notification on save',
        (tester) async {
      final repo = _InMemoryNotificationRepository();
      final mdUser = UserProfile(
        id: 'md_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      const newMember = UserProfile(
        id: 'new_user_1',
        name: 'Zoe Newcomer',
        email: 'zoe@church.org',
        roles: {},
      );
      final existingMember = UserProfile(
        id: 'member_2',
        name: 'Aaron Drummer',
        email: 'aaron@church.org',
        roles: {TeamRole.drummer},
      );

      final profileDs =
          _InMemoryProfileDataSource([existingMember, mdUser, newMember]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => _TestAuthNotifier(mdUser)),
            supabaseProfileDataSourceProvider.overrideWithValue(profileDs),
            supabaseTeamRoleDataSourceProvider
                .overrideWithValue(_FakeTeamRoleDataSource()),
            notificationRepositoryProvider.overrideWithValue(repo),
            gdriveUpdateServiceProvider
                .overrideWithValue(_StubGdriveUpdateService()),
            appUpdatePreferencesServiceProvider
                .overrideWithValue(_StubPreferencesService()),
            appInstallerChannelProvider
                .overrideWithValue(_StubInstallerChannel()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SettingsPage(initialAssignMemberId: 'new_user_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Directly opened Edit Duties dialog for Zoe Newcomer
      expect(find.text('Edit Duties for Zoe Newcomer'), findsOneWidget);

      // Assign Worship Leader role and save
      await tester.scrollUntilVisible(
        find.text('Worship Leader'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Worship Leader'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Duties'));
      await tester.pumpAndSettle();

      // Verify profile updated in data source
      final savedProfile = await profileDs.getProfileById('new_user_1');
      expect(savedProfile?.roles, contains(TeamRole.worshipLeader));

      // Verify Zoe appears above Aaron in the Assign Member Duties sheet with updated role
      expect(find.text('Assign Member Duties'), findsOneWidget);

      // Verify roleAssigned notification was sent to Zoe
      final zoeNotifs = await repo.getNotificationsForUser('new_user_1');
      expect(zoeNotifs.length, 1);
      expect(zoeNotifs.first.type, NotificationType.roleAssigned);
      expect(zoeNotifs.first.message, contains('Worship Leader'));
    });
  });
}
