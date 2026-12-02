import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../notifications/data/repositories/notification_repository_impl.dart';
import '../../../notifications/domain/repositories/notification_repository.dart';
import '../../../notifications/domain/services/schedule_notification_service.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../domain/entities/event.dart';
import '../datasources/supabase_event_data_source.dart';
import '../models/event_model.dart';

abstract class EventRepository {
  Future<List<Event>> getEvents();
  Future<Event?> getEventById(String id);
  Future<Event> createOrUpdateEvent(
    Event event, {
    bool notify = true,
    bool isNewSchedule = true,
    bool? hasSetlist,
  });
  Future<void> deleteEvent(String id);
  Future<void> confirmAssignment(String eventId, String userId);
  Future<void> setAssignmentAvailability(
    String eventId,
    String userId,
    bool isAvailable, {
    String? userName,
  });
  Future<void> setRoleAvailability(
    String eventId,
    TeamRole role,
    UserProfile user,
    bool isAvailable,
  );
}

class EventRepositoryImpl implements EventRepository {
  final SupabaseEventDataSource supabaseDataSource;
  final NotificationRepository? notificationRepository;
  final ScheduleNotificationService? scheduleNotificationService;

  EventRepositoryImpl({
    required this.supabaseDataSource,
    this.notificationRepository,
    this.scheduleNotificationService,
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
  Future<Event> createOrUpdateEvent(
    Event event, {
    bool notify = true,
    bool isNewSchedule = true,
    bool? hasSetlist,
  }) async {
    final model = EventModel.fromEntity(event);
    final saved = await supabaseDataSource.saveEvent(model);

    if (notify) {
      final service = scheduleNotificationService ??
          (notificationRepository != null
              ? ScheduleNotificationService(notificationRepository: notificationRepository!)
              : null);
      if (service != null) {
        await service.notifyForSchedule(
          saved,
          isNewSchedule: isNewSchedule,
          hasSetlist: hasSetlist,
        );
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
    await setAssignmentAvailability(eventId, userId, true);
  }

  @override
  Future<void> setAssignmentAvailability(
    String eventId,
    String userId,
    bool isAvailable, {
    String? userName,
  }) async {
    final existing = await getEventById(eventId);
    if (existing == null) return;

    final updated = _applyAvailability(
      existing,
      userId: userId,
      userName: userName,
      isAvailable: isAvailable,
    );
    await createOrUpdateEvent(updated, notify: false);
  }

  @override
  Future<void> setRoleAvailability(
    String eventId,
    TeamRole role,
    UserProfile user,
    bool isAvailable,
  ) async {
    final existing = await getEventById(eventId);
    if (existing == null) return;

    final updatedMembers = Map<TeamRole, List<UserProfile>>.from(
      existing.assignedMembers.map((k, v) => MapEntry(k, List<UserProfile>.from(v))),
    );
    final currentRoleMembers = updatedMembers[role] ?? <UserProfile>[];
    final alreadyAssigned = currentRoleMembers.any(
      (m) =>
          m.id == user.id ||
          (m.name.trim().isNotEmpty &&
              m.name.trim().toLowerCase() == user.name.trim().toLowerCase()),
    );

    if (isAvailable && !alreadyAssigned) {
      currentRoleMembers.add(user);
      updatedMembers[role] = currentRoleMembers;
    }

    final updated = _applyAvailability(
      existing.copyWith(assignedMembers: updatedMembers),
      userId: user.id,
      userName: user.name,
      isAvailable: isAvailable,
    );
    await createOrUpdateEvent(updated, notify: false);
  }

  Event _applyAvailability(
    Event existing, {
    required String userId,
    String? userName,
    required bool isAvailable,
  }) {
    final updatedConfirmed = Set<String>.from(existing.confirmedUserIds);
    final updatedDeclined = Set<String>.from(existing.declinedUserIds);
    final identifiers = <String>[
      userId,
      if (userName != null && userName.isNotEmpty) userName,
    ];

    if (isAvailable) {
      updatedConfirmed.addAll(identifiers);
      updatedDeclined.removeAll(identifiers);
    } else {
      updatedDeclined.addAll(identifiers);
      updatedConfirmed.removeAll(identifiers);
    }

    return existing.copyWith(
      confirmedUserIds: updatedConfirmed,
      declinedUserIds: updatedDeclined,
    );
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  final supabaseDataSource = ref.watch(supabaseEventDataSourceProvider);
  final notificationRepo = ref.watch(notificationRepositoryProvider);
  final scheduleNotificationService = ref.watch(scheduleNotificationServiceProvider);
  return EventRepositoryImpl(
    supabaseDataSource: supabaseDataSource,
    notificationRepository: notificationRepo,
    scheduleNotificationService: scheduleNotificationService,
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
