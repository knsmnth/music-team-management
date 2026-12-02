import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/utils/uuid_helper.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/dashboard/presentation/dashboard_screen.dart';
import 'package:worship_management/features/notifications/data/datasources/supabase_notification_data_source.dart';
import 'package:worship_management/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:worship_management/features/notifications/domain/entities/notification_item.dart';
import 'package:worship_management/features/notifications/domain/repositories/notification_repository.dart';
import 'package:worship_management/features/notifications/domain/services/schedule_notification_service.dart';
import 'package:worship_management/features/notifications/presentation/widgets/notification_center_modal.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_profile_data_source.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/data/datasources/supabase_event_data_source.dart';
import 'package:worship_management/features/service_calendar/data/models/event_model.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/setlists/data/datasources/supabase_setlist_data_source.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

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
  Future<List<NotificationItem>> getNotificationsForUser(String userId, {String? userName}) async {
    return store.values.where((n) {
      if (n.userId == userId) return true;
      if (userName != null && n.userId.toLowerCase() == userName.toLowerCase()) return true;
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

class _FakeProfileDataSource implements SupabaseProfileDataSource {
  final List<UserProfile> profiles;
  _FakeProfileDataSource(this.profiles);

  @override
  Future<List<UserProfile>> getAllProfiles() async => profiles;

  @override
  Future<UserProfile?> getProfileById(String id) async =>
      profiles.where((p) => p.id == id).firstOrNull;

  @override
  Future<void> upsertProfile(UserProfile profile) async {}
}

class _FakeSetlistDataSource implements SupabaseSetlistDataSource {
  final List<Setlist> setlists;
  _FakeSetlistDataSource(this.setlists);

  @override
  Future<void> deleteSetlist(String id) async {}

  @override
  Future<Setlist?> getSetlistByEventId(String eventId) async =>
      setlists.where((s) => s.eventId == eventId).firstOrNull;

  @override
  Future<Setlist?> getSetlistById(String id) async =>
      setlists.where((s) => s.id == id).firstOrNull;

  @override
  Future<List<Setlist>> getSetlists() async => setlists;

  @override
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer) async {}

  @override
  Future<Setlist> saveSetlist(Setlist setlist) async {
    setlists.add(setlist);
    return setlist;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Event Assignment & Setlist Notifications System Tests', () {
    test('NotificationItem correctly identifies 29-day expiration', () {
      final activeNotif = NotificationItem(
        id: 'n1',
        userId: 'u1',
        title: 'Event Assignment',
        message: 'You have been assigned',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
      );
      expect(activeNotif.isExpired, isFalse);

      final expiredNotif = NotificationItem(
        id: 'n2',
        userId: 'u1',
        title: 'Old Assignment',
        message: 'Old notification',
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
      );
      expect(expiredNotif.isExpired, isTrue);
    });

    test('Event creation auto-dispatches dual notifications for Worship Leader', () async {
      final notifDataSource = SupabaseNotificationDataSourceImpl(null);
      final notifRepo = NotificationRepositoryImpl(notifDataSource);
      final eventDataSource = SupabaseEventDataSourceImpl(null);
      final eventRepo = EventRepositoryImpl(
        supabaseDataSource: eventDataSource,
        notificationRepository: notifRepo,
      );

      final worshipLeader = UserProfile(
        id: 'user_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.worshipLeader, TeamRole.pastor},
      );

      final drummer = UserProfile(
        id: 'user_david',
        name: 'David Lee',
        email: 'david@church.org',
        roles: {TeamRole.drummer},
      );

      final newEvent = Event(
        id: 'event_test_100',
        title: 'Sunday Worship Celebration',
        dateTime: DateTime.now().add(const Duration(days: 3)),
        startTime: '9:00 AM',
        endTime: '11:00 AM',
        location: 'Main Sanctuary',
        status: 'Scheduled',
        assignedMembers: {
          TeamRole.worshipLeader: [worshipLeader],
          TeamRole.drummer: [drummer],
        },
        fastSongs: const [],
        slowSongs: const [],
        youtubeLinks: const [],
      );

      await eventRepo.createOrUpdateEvent(newEvent);

      // Verify Pastor Alex received 2 notifications (Assignment + Setlist Preparation)
      final alexNotifications = await notifRepo.getNotificationsForUser('user_alex');
      expect(alexNotifications.length, greaterThanOrEqualTo(2));
      expect(alexNotifications.any((n) => n.type == NotificationType.eventAssignment), isTrue);
      expect(alexNotifications.any((n) => n.type == NotificationType.setlistAction), isTrue);

      // Verify David Lee received 1 assignment notification
      final davidNotifications = await notifRepo.getNotificationsForUser('user_david');
      expect(davidNotifications.length, greaterThanOrEqualTo(1));
      expect(davidNotifications.any((n) => n.type == NotificationType.eventAssignment), isTrue);
    });

    testWidgets('Dashboard renders top right Notification Bell icon and unread badge', (tester) async {
      final container = ProviderContainer();
      final user = UserProfile(
        id: 'user_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.worshipLeader, TeamRole.pastor},
      );

      container.read(authProvider.notifier).updateActiveProfile(user);

      // Seed a notification
      final notifDataSource = SupabaseNotificationDataSourceImpl(null);
      await notifDataSource.insertNotification(
        NotificationItem(
          id: 'test_n1',
          userId: 'user_alex',
          title: 'New Assignment: Youth Night Worship',
          message: 'You have been assigned as Worship Leader.',
          type: NotificationType.eventAssignment,
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Dashboard brand header has BANSAY and Notification icon
      expect(find.text('BANSAY'), findsOneWidget);
      expect(find.byTooltip('Notifications'), findsOneWidget);
    });

    testWidgets('NotificationCenterModal renders active notifications and 29-day disclaimer', (tester) async {
      final notifDataSource = SupabaseNotificationDataSourceImpl(null);
      final container = ProviderContainer(
        overrides: [
          supabaseNotificationDataSourceProvider.overrideWithValue(notifDataSource),
        ],
      );
      final user = UserProfile(
        id: 'user_alex',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.worshipLeader},
      );

      container.read(authProvider.notifier).updateActiveProfile(user);

      await notifDataSource.insertNotification(
        NotificationItem(
          id: 'test_n2',
          userId: 'user_alex',
          title: 'Setlist Preparation: Sunday Worship',
          message: 'Please prepare the song list.',
          type: NotificationType.setlistAction,
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: NotificationCenterModal(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Setlist Preparation: Sunday Worship'), findsOneWidget);
      expect(find.text('Notifications automatically expire after 29 days.'), findsOneWidget);
    });

    test('New schedule notifies assigned users once, gives unassigned members New Schedule only, and prompts Song Leader', () async {
      final notifRepo = _InMemoryNotificationRepository();
      final eventDataSource = SupabaseEventDataSourceImpl(null);
      final songLeader = UserProfile(
        id: 'u_leader',
        name: 'Song Leader Alex',
        email: 'alex@church.org',
        roles: {TeamRole.worshipLeader},
      );
      final emcee = UserProfile(
        id: 'u_emcee',
        name: 'Emcee Sam',
        email: 'sam@church.org',
        roles: {TeamRole.emcee},
      );
      final unassignedSinger = UserProfile(
        id: 'u_singer',
        name: 'Jane Singer',
        email: 'jane@church.org',
        roles: {TeamRole.singer, TeamRole.worshipLeader},
      );
      final otherMember = UserProfile(
        id: 'u_media',
        name: 'Mia Media',
        email: 'mia@church.org',
        roles: {TeamRole.mediaOperator},
      );

      final service = ScheduleNotificationService(
        notificationRepository: notifRepo,
        profileDataSource: _FakeProfileDataSource([songLeader, emcee, unassignedSinger, otherMember]),
        eventDataSource: eventDataSource,
        setlistDataSource: _FakeSetlistDataSource([]),
      );
      final eventRepo = EventRepositoryImpl(
        supabaseDataSource: eventDataSource,
        notificationRepository: notifRepo,
        scheduleNotificationService: service,
      );

      final event = Event(
        id: '11111111-1111-4111-a111-111111111199',
        title: 'Midweek Prayer Service',
        dateTime: DateTime.now().add(const Duration(days: 5)),
        location: 'Chapel',
        assignedMembers: {
          TeamRole.worshipLeader: [songLeader],
          TeamRole.emcee: [emcee],
          TeamRole.singer: const [], // open/unfilled role slot under schedule
        },
      );

      await eventRepo.createOrUpdateEvent(event, isNewSchedule: true);

      // Assigned Song leader gets exactly 1 availability prompt + 1 setlist prep prompt (no id+name duplicates)
      final leaderNotifs = await notifRepo.getNotificationsForUser('u_leader', userName: 'Song Leader Alex');
      expect(leaderNotifs.where((n) => n.type == NotificationType.eventAssignment), hasLength(1));
      expect(leaderNotifs.where((n) => n.type == NotificationType.setlistAction), hasLength(1));

      // Emcee gets 1 availability prompt ONLY (no setlist preparation prompt)
      final emceeNotifs = await notifRepo.getNotificationsForUser('u_emcee', userName: 'Emcee Sam');
      expect(emceeNotifs.where((n) => n.type == NotificationType.eventAssignment), hasLength(1));
      expect(emceeNotifs.any((n) => n.type == NotificationType.setlistAction), isFalse);

      // Unassigned user holding Worship Leader / Singer role does NOT get Confirm Availability; gets New Schedule only
      final singerNotifs = await notifRepo.getNotificationsForUser('u_singer', userName: 'Jane Singer');
      expect(singerNotifs.any((n) => n.type == NotificationType.eventAssignment), isFalse);
      expect(singerNotifs.any((n) => n.type == NotificationType.setlistAction), isFalse);
      expect(singerNotifs.where((n) => n.type == NotificationType.scheduleCreated), hasLength(1));

      // Non-assigned team member gets general scheduleCreated alert
      final mediaNotifs = await notifRepo.getNotificationsForUser('u_media', userName: 'Mia Media');
      expect(mediaNotifs.where((n) => n.type == NotificationType.scheduleCreated), hasLength(1));
      expect(mediaNotifs.any((n) => n.type == NotificationType.eventAssignment), isFalse);

      // Confirming availability must NOT re-send assignment notifications
      final countBefore = notifRepo.store.length;
      await eventRepo.setAssignmentAvailability(event.id, emcee.id, true, userName: emcee.name);
      expect(notifRepo.store.length, equals(countBefore));
      final updatedEvent = await eventRepo.getEventById(event.id);
      expect(updatedEvent!.hasConfirmed(emcee.id), isTrue);
    });

    test('Setlist added notifies event participants with setlistId', () async {
      final notifRepo = _InMemoryNotificationRepository();
      final eventDataSource = SupabaseEventDataSourceImpl(null);
      final singer = UserProfile(
        id: 'u_singer_2',
        name: 'Clara',
        email: 'clara@church.org',
        roles: {TeamRole.singer},
      );
      final unassignedSinger = UserProfile(
        id: 'u_singer_unassigned',
        name: 'Leo',
        email: 'leo@church.org',
        roles: {TeamRole.singer},
      );
      final event = Event(
        id: '22222222-2222-4222-a222-222222222299',
        title: 'Sunday Morning',
        dateTime: DateTime.now().add(const Duration(days: 6)),
        location: 'Main Hall',
        assignedMembers: {
          TeamRole.singer: [singer],
        },
      );
      await eventDataSource.saveEvent(EventModel.fromEntity(event));

      final service = ScheduleNotificationService(
        notificationRepository: notifRepo,
        profileDataSource: _FakeProfileDataSource([singer, unassignedSinger]),
        eventDataSource: eventDataSource,
        setlistDataSource: _FakeSetlistDataSource([]),
      );

      final setlist = Setlist(
        id: '33333333-3333-4333-a333-333333333399',
        eventId: event.id,
        eventTitle: event.title,
        title: 'Sunday Morning Lineup',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        categories: const [
          SetlistCategory(
            id: 'c1',
            name: 'Worship',
            songs: [
              Song(
                id: 's1',
                title: 'Way Maker',
                artist: 'Sinach',
                originalKey: 'E',
                content: '[E]You are here',
              ),
            ],
          ),
        ],
      );

      await service.notifySetlistAdded(setlist, event: event);

      final singerNotifs = await notifRepo.getNotificationsForUser('u_singer_2');
      expect(singerNotifs.any((n) => n.type == NotificationType.setlistAction && n.setlistId == setlist.id), isTrue);
      final unassignedNotifs = await notifRepo.getNotificationsForUser('u_singer_unassigned');
      expect(unassignedNotifs, isEmpty);
    });

    test('3-day missing-setlist reminder targets Song Leader only for events within 0-3 days without setlist', () async {
      final notifRepo = _InMemoryNotificationRepository();
      final eventDataSource = SupabaseEventDataSourceImpl(null);
      final songLeader = UserProfile(
        id: 'u_sl',
        name: 'Leader Luke',
        email: 'luke@church.org',
        roles: {TeamRole.worshipLeader},
      );

      final now = DateTime(2026, 12, 1, 9, 0);
      final dueEvent = Event(
        id: '44444444-4444-4444-a444-444444444401',
        title: 'Due In 2 Days',
        dateTime: DateTime(2026, 12, 3, 9, 0),
        location: 'Main Sanctuary',
        assignedMembers: {
          TeamRole.worshipLeader: [songLeader],
        },
      );
      final farEvent = Event(
        id: '44444444-4444-4444-a444-444444444402',
        title: 'Far Event In 6 Days',
        dateTime: DateTime(2026, 12, 7, 9, 0),
        location: 'Main Sanctuary',
        assignedMembers: {
          TeamRole.worshipLeader: [songLeader],
        },
      );
      final coveredEvent = Event(
        id: '44444444-4444-4444-a444-444444444403',
        title: 'Covered In 1 Day',
        dateTime: DateTime(2026, 12, 2, 9, 0),
        location: 'Main Sanctuary',
        assignedMembers: {
          TeamRole.worshipLeader: [songLeader],
        },
      );

      await eventDataSource.saveEvent(EventModel.fromEntity(dueEvent));
      await eventDataSource.saveEvent(EventModel.fromEntity(farEvent));
      await eventDataSource.saveEvent(EventModel.fromEntity(coveredEvent));

      final coveredSetlist = Setlist(
        id: '55555555-5555-4555-a555-555555555501',
        eventId: coveredEvent.id,
        eventTitle: coveredEvent.title,
        title: 'Covered Lineup',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
        categories: const [
          SetlistCategory(
            id: 'c1',
            name: 'Praise',
            songs: [
              Song(
                id: 's1',
                title: 'Living Hope',
                artist: 'Phil Wickham',
                originalKey: 'Eb',
                content: '[Eb]How great',
              ),
            ],
          ),
        ],
      );

      final service = ScheduleNotificationService(
        notificationRepository: notifRepo,
        profileDataSource: _FakeProfileDataSource([songLeader]),
        eventDataSource: eventDataSource,
        setlistDataSource: _FakeSetlistDataSource([coveredSetlist]),
      );

      await service.checkAndDispatchThreeDayReminders(now: now);

      final reminders = (await notifRepo.getNotificationsForUser('u_sl'))
          .where((n) => n.type == NotificationType.setlistReminder)
          .toList();
      expect(reminders, hasLength(1));
      expect(reminders.first.eventId, equals(dueEvent.id));

      // Second check deduplicates with the same deterministic UUID
      await service.checkAndDispatchThreeDayReminders(now: now);
      final remindersAfter = (await notifRepo.getNotificationsForUser('u_sl'))
          .where((n) => n.type == NotificationType.setlistReminder)
          .toList();
      expect(remindersAfter, hasLength(1));
    });

    testWidgets('NotificationCenterModal shows inline Available/Unavailable buttons and updates event', (tester) async {
      final notifRepo = _InMemoryNotificationRepository();
      final eventDataSource = SupabaseEventDataSourceImpl(null);
      final user = UserProfile(
        id: 'u_inline',
        name: 'Daniel',
        email: 'daniel@church.org',
        roles: {TeamRole.drummer},
      );
      final event = Event(
        id: '66666666-6666-4666-a666-666666666601',
        title: 'Friday Youth Night',
        dateTime: DateTime.now().add(const Duration(days: 4)),
        location: 'Youth Hall',
        assignedMembers: {
          TeamRole.drummer: [user],
        },
      );
      await eventDataSource.saveEvent(EventModel.fromEntity(event));

      await notifRepo.sendNotification(
        NotificationItem(
          id: 'notif_inline_1',
          userId: user.id,
          title: 'Confirm Availability: ${event.title}',
          message: 'Please confirm your availability.',
          type: NotificationType.eventAssignment,
          eventId: event.id,
          createdAt: DateTime.now(),
        ),
      );

      final container = ProviderContainer(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(notifRepo),
          supabaseEventDataSourceProvider.overrideWithValue(eventDataSource),
        ],
      );
      addTearDown(container.dispose);
      container.read(authProvider.notifier).updateActiveProfile(user);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: NotificationCenterModal()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Available'), findsOneWidget);
      expect(find.text('Unavailable'), findsOneWidget);

      await tester.tap(find.text('Available'));
      await tester.pumpAndSettle();

      final refreshedEvent = await eventDataSource.getEventById(event.id);
      expect(refreshedEvent!.hasConfirmed(user.id), isTrue);
    });
  });
}
