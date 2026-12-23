import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../models/song_model.dart';

abstract class SupabaseSongDataSource {
  Future<List<SongModel>> getSongs();
  Future<SongModel> saveSong(SongModel song);
  Future<void> deleteSong(String id);
}

class SupabaseSongDataSourceImpl implements SupabaseSongDataSource {
  final SupabaseClient? client;

  SupabaseSongDataSourceImpl(this.client);

  @override
  Future<List<SongModel>> getSongs() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('songs')
          .select()
          .order('created_at', ascending: false)
          .timeout(SupabaseConfig.requestTimeout);

      final list = response as List<dynamic>;
      return list.map((json) => SongModel.fromJson(json as Map<String, dynamic>)).toList();
    } catch (e, stack) {
      debugPrint('[SupabaseSongDataSource] Error fetching songs: $e\n$stack');
      rethrow;
    }
  }

  @override
  Future<SongModel> saveSong(SongModel song) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      if (supabase.auth.currentSession == null) {
        throw StateError(
          'AUTH_SESSION_MISSING: No active Supabase session.',
        );
      }
      final data = song.toSupabaseJson();

      final dynamic response;
      if (data.containsKey('id')) {
        response = await supabase
            .from('songs')
            .upsert(data)
            .select()
            .single()
            .timeout(SupabaseConfig.writeTimeout);
      } else {
        response = await supabase
            .from('songs')
            .insert(data)
            .select()
            .single()
            .timeout(SupabaseConfig.writeTimeout);
      }

      return SongModel.fromJson(response as Map<String, dynamic>);
    } catch (e, stack) {
      debugPrint('[SupabaseSongDataSource] Error saving song "${song.title}": $e\n$stack');
      rethrow;
    }
  }

  @override
  Future<void> deleteSong(String id) async {
    final isUuid = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(id);

    if (!isUuid) {
      // Local or non-UUID ID, skip remote deletion
      return;
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('songs').delete().eq('id', id);
    } catch (e, stack) {
      debugPrint('[SupabaseSongDataSource] Error deleting song $id: $e\n$stack');
      rethrow;
    }
  }
}

final supabaseSongDataSourceProvider = Provider<SupabaseSongDataSource>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return SupabaseSongDataSourceImpl(client);
});
