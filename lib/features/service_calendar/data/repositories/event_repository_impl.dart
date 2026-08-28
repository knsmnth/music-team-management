import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../notifications/data/repositories/notification_repository_impl.dart';
import '../../../notifications/domain/entities/notification_item.dart';
import '../../../notifications/domain/repositories/notification_repository.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../domain/entities/event.dart';
import '../datasources/supabase_event_data_source.dart';
import '../models/event_model.dart';

abstract class EventRepository {
  Future<List<Event>> getEvents();
  Future<Event?> getEventById(String id);
  Future<Event> createOrUpdateEvent(Event event);
  Future<void> deleteEvent(String id);
  Future<void> confirmAssignment(String eventId, String userId);
  Future<void> setAssignmentAvailability(String eventId, String userId, bool isAvailable, {String? userName});
}

class EventRepositoryImpl implements EventRepository {
  final SupabaseEventDataSource supabaseDataSource;
  final NotificationRepository? notificationRepository;

  EventRepositoryImpl({
    required this.supabaseDataSource,
    this.notificationRepository,
  });

  @override
  Future<List<Event>> getEvents() async {
    final models = await supabaseDataSource.getEvents();
    return models;
  }

  @override
  Future<Event?> getEventById(String id) async {
    return await supabaseDataSource.getEventById(id);
  }

  @override
  Future<Event> createOrUpdateEvent(Event event) async {
    final model = EventModel.fromEntity(event);
    final saved = await supabaseDataSource.saveEvent(model);

    // Auto-dispatch assignment notifications if notificationRepository is present
    if (notificationRepository != null && event.assignedMembers.isNotEmpty) {
      final dateStr = DateFormat('MMM d').format(event.dateTime);
      for (final entry in event.assignedMembers.entries) {
        final role = entry.key;
        final isWorshipLeaderOrEmcee = role == TeamRole.worshipLeader ||
            role.name.toLowerCase().contains('worship') ||
            role.name.toLowerCase().contains('emcee') ||
            role.name.toLowerCase().contains('mc') ||
            role.displayName.toLowerCase().contains('worship') ||
            role.displayName.toLowerCase().contains('emcee') ||
            role.displayName.toLowerCase().contains('mc');

        for (final member in entry.value) {
          // 1. Role Assignment Notification
          final notif = NotificationItem(
            id: 'notif_assign_${saved.id}_${member.id}_${role.name}',
            userId: member.id,
            title: 'New Assignment: ${saved.title}',
            message: 'You have been assigned as ${role.displayName} for ${saved.title} on $dateStr.',
            type: NotificationType.eventAssignment,
            eventId: saved.id,
            createdAt: DateTime.now(),
          );
          notificationRepository!.sendNotification(notif).catchError((_) {});

          // If member has name distinct from id, also dispatch by name for demo/offline matching
          if (member.name.isNotEmpty && member.name != member.id) {
            final notifByName = notif.copyWith(
              id: 'notif_assign_${saved.id}_${member.name}_${role.name}',
              userId: member.name,
            );
            notificationRepository!.sendNotification(notifByName).catchError((_) {});
          }

          // 2. Worship Leader & Emcee Setlist Notification
          if (isWorshipLeaderOrEmcee) {
            final setlistNotif = NotificationItem(
              id: 'notif_setlist_${saved.id}_${member.id}',
              userId: member.id,
              title: 'Setlist Preparation: ${saved.title}',
              message: 'Please prepare and finalize the song list for ${saved.title} on $dateStr.',
              type: NotificationType.setlistAction,
              eventId: saved.id,
              createdAt: DateTime.now(),
            );
            notificationRepository!.sendNotification(setlistNotif).catchError((_) {});

            if (member.name.isNotEmpty && member.name != member.id) {
              final setlistNotifByName = setlistNotif.copyWith(
                id: 'notif_setlist_${saved.id}_${member.name}',
                userId: member.name,
              );
              notificationRepository!.sendNotification(setlistNotifByName).catchError((_) {});
            }
          }
        }
      }
    }

    return saved;
  }

  @override
  Future<void> deleteEvent(String id) async {
    await supabaseDataSource.deleteEvent(id);
  }

  @override
  Future<void> confirmAssignment(String eventId, String userId) async {
    final existing = await getEventById(eventId);
    if (existing != null) {
      final updatedConfirmed = Set<String>.from(existing.confirmedUserIds)..add(userId);
      final updatedDeclined = Set<String>.from(existing.declinedUserIds)..remove(userId);
      final updated = existing.copyWith(
        confirmedUserIds: updatedConfirmed,
        declinedUserIds: updatedDeclined,
      );
      await createOrUpdateEvent(updated);
    }
  }

  @override
  Future<void> setAssignmentAvailability(String eventId, String userId, bool isAvailable, {String? userName}) async {
    final existing = await getEventById(eventId);
    if (existing != null) {
      final updatedConfirmed = Set<String>.from(existing.confirmedUserIds);
      final updatedDeclined = Set<String>.from(existing.declinedUserIds);
      if (isAvailable) {
        updatedConfirmed.add(userId);
        if (userName != null && userName.isNotEmpty) updatedConfirmed.add(userName);
        updatedDeclined.remove(userId);
        if (userName != null && userName.isNotEmpty) updatedDeclined.remove(userName);
      } else {
        updatedDeclined.add(userId);
        if (userName != null && userName.isNotEmpty) updatedDeclined.add(userName);
        updatedConfirmed.remove(userId);
        if (userName != null && userName.isNotEmpty) updatedConfirmed.remove(userName);
      }
      final updated = existing.copyWith(
        confirmedUserIds: updatedConfirmed,
        declinedUserIds: updatedDeclined,
      );
      await createOrUpdateEvent(updated);
    }
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  final supabaseDataSource = ref.watch(supabaseEventDataSourceProvider);
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  return EventRepositoryImpl(
    supabaseDataSource: supabaseDataSource,
    notificationRepository: notificationRepo,
  );
});

final eventsRefreshTriggerProvider = StateProvider<int>((ref) => 0);

final eventsStreamProvider = FutureProvider<List<Event>>((ref) async {
  ref.watch(eventsRefreshTriggerProvider);
  final repo = ref.watch(eventRepositoryProvider);
  return await repo.getEvents();
});

final eventByIdProvider = FutureProvider.family<Event?, String>((ref, eventId) async {
  ref.watch(eventsRefreshTriggerProvider);
  final repo = ref.watch(eventRepositoryProvider);
  return await repo.getEventById(eventId);
});
