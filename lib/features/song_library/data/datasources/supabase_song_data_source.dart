import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
          .order('created_at', ascending: false);

      final list = response as List<dynamic>;
      return list.map((json) => SongModel.fromJson(json as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<SongModel> saveSong(SongModel song) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final data = song.toSupabaseJson();

      final response = await supabase
          .from('songs')
          .upsert(data)
          .select()
          .single();

      return SongModel.fromJson(response);
    } catch (_) {
      // Return the song as is if network or permissions fail
      return song;
    }
  }

  @override
  Future<void> deleteSong(String id) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      await supabase.from('songs').delete().eq('id', id);
    } catch (_) {}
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
