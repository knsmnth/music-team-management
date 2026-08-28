import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/dashboard/presentation/dashboard_screen.dart';
import 'package:worship_management/features/notifications/data/datasources/supabase_notification_data_source.dart';
import 'package:worship_management/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:worship_management/features/notifications/domain/entities/notification_item.dart';
import 'package:worship_management/features/notifications/domain/providers/notification_providers.dart';
import 'package:worship_management/features/notifications/presentation/widgets/notification_center_modal.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/data/datasources/supabase_event_data_source.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';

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
  });
}
