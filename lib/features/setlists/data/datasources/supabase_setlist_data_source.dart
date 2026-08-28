import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/setlist.dart';

abstract class SupabaseSetlistDataSource {
  Future<List<Setlist>> getSetlists();
  Future<Setlist?> getSetlistByEventId(String eventId);
  Future<Setlist?> getSetlistById(String id);
  Future<Setlist> saveSetlist(Setlist setlist);
  Future<void> deleteSetlist(String id);
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer);
}

class SupabaseSetlistDataSourceImpl implements SupabaseSetlistDataSource {
  final SupabaseClient? client;

  SupabaseSetlistDataSourceImpl(this.client);

  @override
  Future<List<Setlist>> getSetlists() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('setlists')
          .select()
          .order('created_at', ascending: false);

      final list = response as List<dynamic>;
      return list.map((json) => Setlist.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error fetching setlists: $e\n$stack');
      return [];
    }
  }

  @override
  Future<Setlist?> getSetlistByEventId(String eventId) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final isUuid = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(eventId);

      if (!isUuid) return null;

      final response = await supabase
          .from('setlists')
          .select()
          .eq('event_id', eventId)
          .maybeSingle();

      if (response == null) return null;
      return Setlist.fromJson(response);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error fetching setlist for event $eventId: $e\n$stack');
      return null;
    }
  }

  @override
  Future<Setlist?> getSetlistById(String id) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final isUuid = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(id);

      if (!isUuid) return null;

      final response = await supabase
          .from('setlists')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return Setlist.fromJson(response);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error fetching setlist $id: $e\n$stack');
      return null;
    }
  }

  @override
  Future<Setlist> saveSetlist(Setlist setlist) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final data = <String, dynamic>{
        'event_title': setlist.eventTitle,
        'event_date': setlist.eventDate?.toIso8601String(),
        'title': setlist.title,
        'status': setlist.status,
        'created_by': setlist.createdBy,
        'cover_image_url': setlist.coverImageUrl,
        'categories': setlist.categories.map((c) => c.toJson()).toList(),
        'viewers': setlist.viewers.map((v) => v.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      final isUuid = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(setlist.id);
      if (isUuid) {
        data['id'] = setlist.id;
      }

      final isEventUuid = RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(setlist.eventId);
      if (isEventUuid) {
        data['event_id'] = setlist.eventId;
      }

      final dynamic response;
      if (data.containsKey('id')) {
        response = await supabase
            .from('setlists')
            .upsert(data)
            .select()
            .single();
      } else {
        response = await supabase
            .from('setlists')
            .insert(data)
            .select()
            .single();
      }

      return Setlist.fromJson(response as Map<String, dynamic>);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error saving setlist "${setlist.title}": $e\n$stack');
      return setlist;
    }
  }

  @override
  Future<void> deleteSetlist(String id) async {
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(id);

    if (!isUuid) return;

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('setlists').delete().eq('id', id);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error deleting setlist $id: $e\n$stack');
    }
  }

  @override
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer) async {
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(setlistId);

    if (!isUuid) return;

    try {
      final supabase = client ?? Supabase.instance.client;
      final setlist = await getSetlistById(setlistId);
      if (setlist == null) return;

      // Update or append viewer
      final existingIndex = setlist.viewers.indexWhere((v) => v.userId == viewer.userId || v.name == viewer.name);
      List<SetlistViewer> updatedViewers;
      if (existingIndex >= 0) {
        updatedViewers = List<SetlistViewer>.from(setlist.viewers);
        updatedViewers[existingIndex] = viewer;
      } else {
        updatedViewers = [...setlist.viewers, viewer];
      }

      await supabase.from('setlists').update({
        'viewers': updatedViewers.map((v) => v.toJson()).toList(),
      }).eq('id', setlistId);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error recording view for setlist $setlistId: $e\n$stack');
    }
  }
}

final supabaseSetlistDataSourceProvider = Provider<SupabaseSetlistDataSource>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return SupabaseSetlistDataSourceImpl(client);
});
