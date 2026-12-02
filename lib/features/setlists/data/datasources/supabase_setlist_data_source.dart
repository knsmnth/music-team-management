import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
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

  static String _generateUuid() {
    final rand = DateTime.now().microsecondsSinceEpoch;
    final hex = rand.toRadixString(16).padLeft(12, '0');
    final cleanHex = hex.length > 12 ? hex.substring(hex.length - 12) : hex.padLeft(12, '0');
    return '00000000-0000-4000-a000-$cleanHex';
  }

  static String? _sanitizeUuid(String? rawId) {
    if (rawId == null || rawId.trim().isEmpty) return null;
    final clean = rawId.trim();
    final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (uuidRegex.hasMatch(clean)) return clean;
    if (clean == 'event_001' || clean == '1') return '10000000-0000-0000-0000-000000000001';
    if (clean == 'event_002' || clean == '2') return '10000000-0000-0000-0000-000000000002';
    if (clean == 'event_003' || clean == '3') return '10000000-0000-0000-0000-000000000003';
    
    // Hash-based deterministic 12-character hex suffix
    final hex = clean.hashCode.abs().toRadixString(16).padLeft(12, '0');
    final paddedHex = hex.length > 12 ? hex.substring(hex.length - 12) : hex.padLeft(12, '0');
    return '00000000-0000-4000-a000-$paddedHex';
  }

  @override
  Future<List<Setlist>> getSetlists() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('setlists')
          .select()
          .order('created_at', ascending: false)
          .timeout(SupabaseConfig.requestTimeout);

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
      final sanitizedEventId = _sanitizeUuid(eventId);
      if (sanitizedEventId == null) return null;

      final response = await supabase
          .from('setlists')
          .select()
          .eq('event_id', sanitizedEventId)
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (response != null) {
        return Setlist.fromJson(response);
      }

      // Fallback: check if setlist was stored with id matching the event id
      final directResponse = await supabase
          .from('setlists')
          .select()
          .eq('id', sanitizedEventId)
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (directResponse != null) {
        return Setlist.fromJson(directResponse);
      }

      return null;
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error fetching setlist for event $eventId: $e\n$stack');
      return null;
    }
  }

  @override
  Future<Setlist?> getSetlistById(String id) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final sanitizedId = _sanitizeUuid(id);
      if (sanitizedId == null) return null;

      final response = await supabase
          .from('setlists')
          .select()
          .eq('id', sanitizedId)
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (response != null) {
        return Setlist.fromJson(response);
      }

      // Also try matching by event_id if not found by primary id
      final eventResponse = await supabase
          .from('setlists')
          .select()
          .eq('event_id', sanitizedId)
          .maybeSingle()
          .timeout(SupabaseConfig.requestTimeout);

      if (eventResponse != null) {
        return Setlist.fromJson(eventResponse);
      }

      return null;
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error fetching setlist $id: $e\n$stack');
      return null;
    }
  }

  @override
  Future<Setlist> saveSetlist(Setlist setlist) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final effectiveId = _sanitizeUuid(setlist.id) ?? _generateUuid();
      final effectiveEventId = _sanitizeUuid(setlist.eventId);

      final data = <String, dynamic>{
        'id': effectiveId,
        'event_title': setlist.eventTitle.isNotEmpty
            ? setlist.eventTitle
            : (setlist.title.isNotEmpty ? setlist.title : 'Worship Service'),
        'event_date': setlist.eventDate?.toIso8601String(),
        'title': setlist.title.isNotEmpty ? setlist.title : 'Untitled Setlist',
        'status': setlist.status.isNotEmpty ? setlist.status : 'Draft',
        'created_by': setlist.createdBy.isNotEmpty ? setlist.createdBy : 'Worship Leader',
        'cover_image_url': setlist.coverImageUrl,
        'categories': setlist.categories.map((c) => c.toJson()).toList(),
        'viewers': setlist.viewers.map((v) => v.toJson()).toList(),
        'video_attachments': setlist.videoAttachments.map((v) => v.toJson()).toList(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (effectiveEventId != null) {
        data['event_id'] = effectiveEventId;
      } else {
        data['event_id'] = null;
      }

      final response = await supabase
          .from('setlists')
          .upsert(data)
          .select()
          .single();

      return Setlist.fromJson(response);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error saving setlist "${setlist.title}": $e\n$stack');
      return setlist;
    }
  }

  @override
  Future<void> deleteSetlist(String id) async {
    final sanitizedId = _sanitizeUuid(id);
    if (sanitizedId == null) return;

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('setlists').delete().eq('id', sanitizedId);
    } catch (e, stack) {
      debugPrint('[SupabaseSetlistDataSource] Error deleting setlist $id: $e\n$stack');
    }
  }

  @override
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer) async {
    final sanitizedId = _sanitizeUuid(setlistId);
    if (sanitizedId == null) return;

    try {
      final supabase = client ?? Supabase.instance.client;
      final setlist = await getSetlistById(sanitizedId);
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
