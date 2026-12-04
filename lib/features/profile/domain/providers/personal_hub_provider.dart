import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../auth/domain/providers/auth_provider.dart';
import '../../../notifications/domain/entities/notification_item.dart';
import '../../../notifications/domain/providers/notification_providers.dart';
import '../../../notifications/domain/services/schedule_notification_service.dart';
import '../../../service_calendar/data/models/event_model.dart';
import '../../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../../service_calendar/domain/entities/event.dart';
import '../../../setlists/data/repositories/setlist_repository_impl.dart';
import '../entities/team_role.dart';
import '../entities/user_profile.dart';

/// Represents an upcoming church event where the active user has one or more
/// assigned duties.
class MyScheduledEvent {
  final Event event;
  final List<TeamRole> myRoles;
  final bool isConfirmed;
  final bool isDeclined;
  final bool isSongLeader;
  final bool needsSetlist;

  const MyScheduledEvent({
    required this.event,
    required this.myRoles,
    required this.isConfirmed,
    required this.isDeclined,
    required this.isSongLeader,
    required this.needsSetlist,
  });

  bool get isPending => !isConfirmed && !isDeclined;

  int get daysUntil {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final eventDay = DateTime(
      event.dateTime.year,
      event.dateTime.month,
      event.dateTime.day,
    );
    return eventDay.difference(today).inDays;
  }
}

enum ChurchTodoType { confirmAvailability, prepareSetlist }

/// Auto-derived actionable task from church schedules & rosters.
class MyChurchTodo {
  final ChurchTodoType type;
  final MyScheduledEvent scheduledEvent;

  const MyChurchTodo({
    required this.type,
    required this.scheduledEvent,
  });
}

bool _matchesUserProfile(UserProfile candidate, UserProfile activeUser) {
  if (candidate.id.trim().isNotEmpty &&
      activeUser.id.trim().isNotEmpty &&
      candidate.id.trim() == activeUser.id.trim()) {
    return true;
  }
  final a = candidate.name.trim().toLowerCase();
  final b = activeUser.name.trim().toLowerCase();
  return a.isNotEmpty && b.isNotEmpty && a == b;
}

/// Upcoming events where the logged-in user is explicitly assigned.
final myUpcomingEventsProvider = Provider<List<MyScheduledEvent>>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return const [];

  final events = ref.watch(eventsStreamProvider).value ?? const <Event>[];
  final setlists = ref.watch(allSetlistsProvider).value ?? const [];

  final eventIdsWithSetlistSongs = <String>{};
  for (final s in setlists) {
    final isCompleteSetlist =
        s.isComplete || (s.categories.isEmpty && s.songCount > 0);
    if (s.eventId.isNotEmpty && isCompleteSetlist) {
      eventIdsWithSetlistSongs.add(s.eventId);
      eventIdsWithSetlistSongs.add(EventModel.sanitizeUuid(s.eventId));
    }
  }

  final now = DateTime.now();
  final startOfToday = DateTime(now.year, now.month, now.day);

  final results = <MyScheduledEvent>[];
  for (final event in events) {
    final eventDay = DateTime(
      event.dateTime.year,
      event.dateTime.month,
      event.dateTime.day,
    );
    if (eventDay.isBefore(startOfToday)) continue;

    final roles = <TeamRole>[];
    for (final entry in event.assignedMembers.entries) {
      final isAssignedHere =
          entry.value.any((member) => _matchesUserProfile(member, user));
      if (isAssignedHere && !roles.contains(entry.key)) {
        roles.add(entry.key);
      }
    }

    final isExplicitLeader = event.worshipLeader != null &&
        _matchesUserProfile(event.worshipLeader!, user);
    if (isExplicitLeader && !roles.contains(TeamRole.worshipLeader)) {
      roles.add(TeamRole.worshipLeader);
    }

    if (roles.isEmpty) continue;

    final isSongLeader = isExplicitLeader ||
        roles.any(ScheduleNotificationService.isSongLeaderRole);
    final hasInlineSongs =
        event.fastSongs.isNotEmpty || event.slowSongs.isNotEmpty;
    final hasLinkedSongs = eventIdsWithSetlistSongs.contains(event.id) ||
        eventIdsWithSetlistSongs.contains(EventModel.sanitizeUuid(event.id));

    results.add(
      MyScheduledEvent(
        event: event,
        myRoles: roles,
        isConfirmed: event.isMemberConfirmed(user),
        isDeclined: event.isMemberDeclined(user),
        isSongLeader: isSongLeader,
        needsSetlist: isSongLeader && !hasInlineSongs && !hasLinkedSongs,
      ),
    );
  }

  results.sort((a, b) => a.event.dateTime.compareTo(b.event.dateTime));
  return results;
});

/// Auto-synced church action items requiring attention from the active user.
final myChurchTodosProvider = Provider<List<MyChurchTodo>>((ref) {
  final upcoming = ref.watch(myUpcomingEventsProvider);
  final items = <MyChurchTodo>[];

  for (final scheduled in upcoming) {
    if (scheduled.isPending) {
      items.add(
        MyChurchTodo(
          type: ChurchTodoType.confirmAvailability,
          scheduledEvent: scheduled,
        ),
      );
    }
    if (scheduled.needsSetlist) {
      items.add(
        MyChurchTodo(
          type: ChurchTodoType.prepareSetlist,
          scheduledEvent: scheduled,
        ),
      );
    }
  }

  return items;
});

/// Recent reminder & assignment notifications for the Profile Reminders view.
final myReminderNotificationsProvider = Provider<List<NotificationItem>>((ref) {
  final notifications = ref.watch(userNotificationsProvider).value ?? const [];
  return notifications
      .where(
        (n) =>
            !n.isRead ||
            n.type == NotificationType.setlistReminder ||
            n.type == NotificationType.setlistAction ||
            n.type == NotificationType.eventAssignment,
      )
      .take(6)
      .toList();
});
