import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/notifications/notification_service.dart';
import '../../../profile/data/datasources/supabase_profile_data_source.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../service_calendar/data/datasources/supabase_event_data_source.dart';
import '../../../service_calendar/data/models/event_model.dart';
import '../../../service_calendar/domain/entities/event.dart';
import '../../../setlists/data/datasources/supabase_setlist_data_source.dart';
import '../../../setlists/domain/entities/setlist.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../entities/notification_item.dart';
import '../repositories/notification_repository.dart';

class _RecipientTarget {
  final UserProfile user;
  final Set<String> roleNames;

  _RecipientTarget({required this.user, Set<String>? roleNames})
      : roleNames = roleNames ?? <String>{};
}

/// Centralizes schedule, role-availability, setlist-added, and 3-day reminder notifications.
class ScheduleNotificationService {
  final NotificationRepository notificationRepository;
  final SupabaseProfileDataSource? profileDataSource;
  final SupabaseEventDataSource? eventDataSource;
  final SupabaseSetlistDataSource? setlistDataSource;
  final NotificationService? notificationService;

  final Set<String> _shownBannerKeys = <String>{};

  ScheduleNotificationService({
    required this.notificationRepository,
    this.profileDataSource,
    this.eventDataSource,
    this.setlistDataSource,
    this.notificationService,
  });

  /// Returns true when [role] represents a Song Leader / Worship Leader.
  static bool isSongLeaderRole(TeamRole role) {
    if (role == TeamRole.worshipLeader) return true;
    final cleanName = role.name.replaceAll('_', '').replaceAll(' ', '').toLowerCase();
    final cleanDisplay = role.displayName.replaceAll('_', '').replaceAll(' ', '').toLowerCase();
    return cleanName == 'worshipleader' ||
        cleanName == 'songleader' ||
        cleanDisplay == 'worshipleader' ||
        cleanDisplay == 'songleader';
  }

  /// Dispatches notifications when a schedule is created or its roster is updated.
  Future<void> notifyForSchedule(
    Event event, {
    bool isNewSchedule = true,
    bool? hasSetlist,
  }) async {
    final resolvedHasSetlist = hasSetlist ?? await _eventHasSetlist(event);
    final allProfiles = await _safeFetchProfiles();
    final dateStr = DateFormat('MMM d').format(event.dateTime);
    final setlistStatus = resolvedHasSetlist
        ? 'A setlist is attached.'
        : 'No setlist has been added yet.';

    final recipients = _collectAssignedRecipients(event);
    final notifiedKeys = <String>{};
    final dispatchFutures = <Future<void>>[];

    // 1. Notify only explicitly assigned users under the schedule to confirm availability
    for (final entry in recipients.entries) {
      notifiedKeys.add(entry.key);
      final user = entry.value.user;
      final rolesText = entry.value.roleNames.join(', ');
      final roleLabel = rolesText.isNotEmpty ? rolesText : 'Team Member';

      dispatchFutures.add(
        _dispatchToUser(
          user: user,
          idSeed: 'notif_assign_${event.id}_${_identityKey(user)}',
          title: 'Confirm Availability: ${event.title}',
          message:
              'You are scheduled under $roleLabel for ${event.title} on $dateStr. $setlistStatus Please confirm your availability.',
          type: NotificationType.eventAssignment,
          eventId: event.id,
        ),
      );
    }

    // 2. Notify remaining team members with a general New Schedule announcement
    if (isNewSchedule) {
      for (final profile in allProfiles) {
        final key = _identityKey(profile);
        if (notifiedKeys.contains(key)) continue;
        notifiedKeys.add(key);

        dispatchFutures.add(
          _dispatchToUser(
            user: profile,
            idSeed: 'notif_schedule_${event.id}_${_identityKey(profile)}',
            title: 'New Schedule: ${event.title}',
            message:
                '${event.title} is scheduled for $dateStr at ${event.location}. $setlistStatus',
            type: NotificationType.scheduleCreated,
            eventId: event.id,
          ),
        );
      }
    }

    // 3. Notify assigned Song Leader(s) to create a setlist if none is attached yet
    if (!resolvedHasSetlist) {
      final songLeaders = _collectAssignedSongLeaders(event);
      for (final leader in songLeaders) {
        dispatchFutures.add(
          _dispatchToUser(
            user: leader,
            idSeed: 'notif_setlist_prep_${event.id}_${_identityKey(leader)}',
            title: 'Setlist Preparation: ${event.title}',
            message:
                'You are assigned as song leader for ${event.title} on $dateStr. Please make the setlist.',
            type: NotificationType.setlistAction,
            eventId: event.id,
          ),
        );
      }
    }

    await Future.wait(dispatchFutures);
  }

  /// Dispatches notifications when a setlist is created or updated for an event.
  Future<void> notifySetlistAdded(Setlist setlist, {Event? event}) async {
    if (setlist.eventId.isEmpty) return;

    Event? targetEvent = event;
    if (targetEvent == null && eventDataSource != null) {
      try {
        targetEvent = await eventDataSource!.getEventById(setlist.eventId);
      } catch (e) {
        debugPrint('[ScheduleNotificationService] Could not fetch event for setlist: $e');
      }
    }

    final recipients = targetEvent != null
        ? _collectAssignedRecipients(targetEvent)
        : <String, _RecipientTarget>{};
    if (recipients.isEmpty) return;

    final targetUsers = recipients.values.map((r) => r.user).toList();
    final eventTitle = targetEvent?.title ??
        (setlist.eventTitle.isNotEmpty ? setlist.eventTitle : setlist.title);
    final eventDate = targetEvent?.dateTime ?? setlist.eventDate;
    final datePart = eventDate != null ? ' for ${DateFormat('MMM d').format(eventDate)}' : '';
    final songWord = setlist.songCount == 1 ? 'song' : 'songs';

    await Future.wait(
      targetUsers.map(
        (user) => _dispatchToUser(
          user: user,
          idSeed: 'notif_setlist_added_${setlist.eventId}_${_identityKey(user)}',
          title: 'Setlist Added: $eventTitle',
          message:
              '${setlist.title} (${setlist.songCount} $songWord) has been added$datePart.',
          type: NotificationType.setlistAction,
          eventId: setlist.eventId,
          setlistId: setlist.id,
        ),
      ),
    );
  }

  /// Checks upcoming events within 0-3 days that still have no setlist and reminds assigned Song Leaders.
  /// Returns the number of reminder notifications dispatched.
  Future<int> checkAndDispatchThreeDayReminders({
    UserProfile? currentUser,
    DateTime? now,
  }) async {
    if (eventDataSource == null) return 0;

    final effectiveNow = now ?? DateTime.now();
    final today = DateTime(effectiveNow.year, effectiveNow.month, effectiveNow.day);

    List<Event> events = [];
    List<Setlist> setlists = [];
    try {
      events = await eventDataSource!.getEvents();
      if (setlistDataSource != null) {
        setlists = await setlistDataSource!.getSetlists();
      }
    } catch (e) {
      debugPrint('[ScheduleNotificationService] 3-day reminder check skipped: $e');
      return 0;
    }

    final eventIdsWithSongs = <String>{};
    for (final s in setlists) {
      if (s.eventId.isNotEmpty && s.songCount > 0) {
        eventIdsWithSongs.add(s.eventId);
        eventIdsWithSongs.add(EventModel.sanitizeUuid(s.eventId));
      }
    }

    int dispatchedCount = 0;

    for (final event in events) {
      final eventDay = DateTime(event.dateTime.year, event.dateTime.month, event.dateTime.day);
      final daysUntil = eventDay.difference(today).inDays;
      if (daysUntil < 0 || daysUntil > 3) continue;

      final hasInlineSongs = event.fastSongs.isNotEmpty || event.slowSongs.isNotEmpty;
      final hasLinkedSetlist = eventIdsWithSongs.contains(event.id) ||
          eventIdsWithSongs.contains(EventModel.sanitizeUuid(event.id));
      if (hasInlineSongs || hasLinkedSetlist) continue;

      final songLeaders = _collectAssignedSongLeaders(event);
      if (songLeaders.isEmpty) continue;

      final dateStr = DateFormat('MMM d').format(event.dateTime);
      final countdownText = daysUntil == 0
          ? 'today'
          : (daysUntil == 1 ? 'tomorrow' : 'in $daysUntil days');

      for (final leader in songLeaders) {
        await _dispatchToUser(
          user: leader,
          idSeed: 'notif_setlist_reminder_${event.id}_${leader.id}',
          title: 'Setlist Reminder: ${event.title}',
          message:
              '${event.title} is $countdownText ($dateStr) and still has no setlist. Tap to create the setlist.',
          type: NotificationType.setlistReminder,
          eventId: event.id,
        );
        dispatchedCount++;

        if (currentUser != null && _matchesUser(leader, currentUser)) {
          final bannerKey = '${event.id}_${leader.id}';
          if (!_shownBannerKeys.contains(bannerKey)) {
            _shownBannerKeys.add(bannerKey);
            notificationService?.showSetlistReminderBanner(
              eventId: event.id,
              eventTitle: event.title,
              countdownText: countdownText,
            );
          }
        }
      }
    }

    return dispatchedCount;
  }

  Future<bool> _eventHasSetlist(Event event) async {
    if (event.fastSongs.isNotEmpty || event.slowSongs.isNotEmpty) return true;
    if (setlistDataSource == null) return false;
    try {
      final existing = await setlistDataSource!.getSetlistByEventId(event.id);
      return existing != null && existing.songCount > 0;
    } catch (_) {
      return false;
    }
  }

  Future<List<UserProfile>> _safeFetchProfiles() async {
    if (profileDataSource == null) return const [];
    try {
      return await profileDataSource!.getAllProfiles();
    } catch (e) {
      debugPrint('[ScheduleNotificationService] Profile fetch skipped: $e');
      return const [];
    }
  }

  Map<String, _RecipientTarget> _collectAssignedRecipients(Event event) {
    final map = <String, _RecipientTarget>{};

    void addTarget(UserProfile user, String roleDisplayName) {
      final key = _identityKey(user);
      final existing = map[key];
      if (existing != null) {
        existing.roleNames.add(roleDisplayName);
      } else {
        map[key] = _RecipientTarget(user: user, roleNames: {roleDisplayName});
      }
    }

    for (final entry in event.assignedMembers.entries) {
      for (final member in entry.value) {
        addTarget(member, entry.key.displayName);
      }
    }

    if (event.worshipLeader != null) {
      addTarget(event.worshipLeader!, TeamRole.worshipLeader.displayName);
    }

    return map;
  }

  List<UserProfile> _collectAssignedSongLeaders(Event event) {
    final leaders = <String, UserProfile>{};

    for (final entry in event.assignedMembers.entries) {
      if (isSongLeaderRole(entry.key)) {
        for (final member in entry.value) {
          leaders[_identityKey(member)] = member;
        }
      }
    }

    if (event.worshipLeader != null) {
      leaders[_identityKey(event.worshipLeader!)] = event.worshipLeader!;
    }

    return leaders.values.toList();
  }

  Future<void> _dispatchToUser({
    required UserProfile user,
    required String idSeed,
    required String title,
    required String message,
    required NotificationType type,
    String? eventId,
    String? setlistId,
  }) async {
    final targetUserId = user.id.trim().isNotEmpty ? user.id.trim() : user.name.trim();
    if (targetUserId.isEmpty) return;

    final notification = NotificationItem(
      id: idSeed,
      userId: targetUserId,
      title: title,
      message: message,
      type: type,
      eventId: eventId,
      setlistId: setlistId,
      createdAt: DateTime.now(),
    );
    await notificationRepository.sendNotification(notification).catchError((_) {});
  }

  String _identityKey(UserProfile user) {
    if (user.id.trim().isNotEmpty) return user.id.trim();
    return user.name.trim().toLowerCase();
  }

  bool _matchesUser(UserProfile a, UserProfile b) {
    if (a.id.isNotEmpty && b.id.isNotEmpty && a.id == b.id) return true;
    return a.name.trim().isNotEmpty &&
        a.name.trim().toLowerCase() == b.name.trim().toLowerCase();
  }
}

final scheduleNotificationServiceProvider = Provider<ScheduleNotificationService>((ref) {
  return ScheduleNotificationService(
    notificationRepository: ref.watch(notificationRepositoryProvider),
    profileDataSource: ref.watch(supabaseProfileDataSourceProvider),
    eventDataSource: ref.watch(supabaseEventDataSourceProvider),
    setlistDataSource: ref.watch(supabaseSetlistDataSourceProvider),
    notificationService: ref.watch(notificationServiceProvider),
  );
});
