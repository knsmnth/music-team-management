import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../models/event_model.dart';

abstract class SupabaseEventDataSource {
  Future<List<EventModel>> getEvents();
  Future<EventModel> saveEvent(EventModel event);
  Future<void> deleteEvent(String id);
  Future<EventModel?> getEventById(String id);
}

class SupabaseEventDataSourceImpl implements SupabaseEventDataSource {
  final SupabaseClient? client;
  final Map<String, EventModel> _memoryCache = {};

  SupabaseEventDataSourceImpl(this.client);

  EventModel _mergeWithCache(EventModel fetched) {
    final validId = EventModel.sanitizeUuid(fetched.id);
    final cached = _memoryCache[fetched.id] ?? _memoryCache[validId];
    if (cached != null) {
      final mergedConfirmed = {...fetched.confirmedUserIds, ...cached.confirmedUserIds};
      final mergedDeclined = {...fetched.declinedUserIds, ...cached.declinedUserIds};

      return EventModel(
        id: fetched.id,
        title: cached.title.isNotEmpty ? cached.title : fetched.title,
        dateTime: fetched.dateTime,
        startTime: fetched.startTime,
        endTime: fetched.endTime,
        location: fetched.location,
        status: fetched.status,
        assignedMembers: cached.assignedMembers,
        worshipLeader: cached.worshipLeader ?? fetched.worshipLeader,
        fastSongs: cached.fastSongs.isNotEmpty ? cached.fastSongs : fetched.fastSongs,
        slowSongs: cached.slowSongs.isNotEmpty ? cached.slowSongs : fetched.slowSongs,
        youtubeLinks: cached.youtubeLinks.isNotEmpty ? cached.youtubeLinks : fetched.youtubeLinks,
        seenUserIds: {...fetched.seenUserIds, ...cached.seenUserIds},
        confirmedUserIds: mergedConfirmed,
        declinedUserIds: mergedDeclined,
      );
    }
    _memoryCache[fetched.id] = fetched;
    _memoryCache[validId] = fetched;
    return fetched;
  }

  @override
  Future<List<EventModel>> getEvents() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('events')
          .select()
          .order('event_date', ascending: true)
          .timeout(SupabaseConfig.requestTimeout);

      final list = response as List<dynamic>;
      final fetchedList = list.map((json) => EventModel.fromJson(json as Map<String, dynamic>)).toList();
      return fetchedList.map((model) => _mergeWithCache(model)).toList();
    } catch (e, stack) {
      debugPrint('[SupabaseEventDataSource] Error fetching events: $e\n$stack');
      return _memoryCache.values.toList();
    }
  }

  @override
  Future<EventModel?> getEventById(String id) async {
    final validId = EventModel.sanitizeUuid(id);
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('events')
          .select()
          .or('id.eq.$id,id.eq.$validId')
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (response == null) {
        return _memoryCache[validId] ?? _memoryCache[id];
      }
      final fetched = EventModel.fromJson(response);
      return _mergeWithCache(fetched);
    } catch (e, stack) {
      debugPrint('[SupabaseEventDataSource] Error fetching event $id: $e\n$stack');
      return _memoryCache[validId] ?? _memoryCache[id];
    }
  }

  @override
  Future<EventModel> saveEvent(EventModel event) async {
    final validId = EventModel.sanitizeUuid(event.id);
    final eventWithValidId = EventModel(
      id: validId,
      title: event.title,
      dateTime: event.dateTime,
      startTime: event.startTime,
      endTime: event.endTime,
      location: event.location,
      status: event.status,
      assignedMembers: event.assignedMembers,
      worshipLeader: event.worshipLeader,
      fastSongs: event.fastSongs,
      slowSongs: event.slowSongs,
      youtubeLinks: event.youtubeLinks,
      seenUserIds: event.seenUserIds,
      confirmedUserIds: event.confirmedUserIds,
      declinedUserIds: event.declinedUserIds,
    );

    _memoryCache[validId] = eventWithValidId;
    _memoryCache[event.id] = eventWithValidId;

    try {
      final supabase = client ?? Supabase.instance.client;
      final data = eventWithValidId.toSupabaseJson();

      final response = await supabase
          .from('events')
          .upsert(data)
          .select()
          .single();

      final saved = EventModel.fromJson(response);
      return _mergeWithCache(saved);
    } catch (e, stack) {
      debugPrint('[SupabaseEventDataSource] Error saving event "${event.title}": $e\n$stack');
      return eventWithValidId;
    }
  }

  @override
  Future<void> deleteEvent(String id) async {
    final validId = EventModel.sanitizeUuid(id);
    _memoryCache.remove(id);
    _memoryCache.remove(validId);

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('events').delete().or('id.eq.$id,id.eq.$validId');
    } catch (e, stack) {
      debugPrint('[SupabaseEventDataSource] Error deleting event $id: $e\n$stack');
    }
  }
}

final supabaseEventDataSourceProvider = Provider<SupabaseEventDataSource>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return SupabaseEventDataSourceImpl(client);
});
