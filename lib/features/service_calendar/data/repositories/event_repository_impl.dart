import 'package:flutter_riverpod/flutter_riverpod.dart';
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

  EventRepositoryImpl({required this.supabaseDataSource});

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
  return EventRepositoryImpl(supabaseDataSource: supabaseDataSource);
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
