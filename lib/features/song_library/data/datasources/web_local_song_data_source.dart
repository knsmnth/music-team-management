import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/song.dart';
import '../dummy_song_data.dart';
import '../models/song_model.dart';
import 'local_song_data_source_interface.dart';

/// Persistent browser-backed [LocalSongDataSource] using `SharedPreferences`
/// (`localStorage` on Web/PWA) so iOS Safari and web users keep offline access
/// to the song library without relying on native Isar files.
class WebLocalSongDataSourceImpl implements LocalSongDataSource {
  static const String storageKey = 'bansay_cached_songs_v1';

  final SharedPreferences _prefs;

  WebLocalSongDataSourceImpl(this._prefs);

  static Future<WebLocalSongDataSourceImpl> init() async {
    final prefs = await SharedPreferences.getInstance();
    return WebLocalSongDataSourceImpl(prefs);
  }

  List<Song> _readAllSync() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.trim().isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => SongModel.fromJson(item).copyWith(isLocal: true))
          .toList();
    } catch (e) {
      debugPrint('[WebLocalSongDataSource] Error decoding cached songs: $e');
      return [];
    }
  }

  Future<void> _writeAll(List<Song> songs) async {
    final encoded = jsonEncode(
      songs.map((s) => SongModel.fromEntity(s.copyWith(isLocal: true)).toJson()).toList(),
    );
    await _prefs.setString(storageKey, encoded);
  }

  @override
  Future<List<Song>> getAllSongs() async {
    return _readAllSync();
  }

  @override
  Future<List<Song>> searchSongs(String query, String category) async {
    final cleanQuery = query.trim().toLowerCase();
    final allSongs = _readAllSync();

    return allSongs.where((song) {
      final matchesQuery = cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          (song.genre != null && song.genre!.toLowerCase().contains(cleanQuery));

      final matchesCategory = category == 'All' ||
          (song.genre != null && song.genre!.toLowerCase() == category.toLowerCase());

      return matchesQuery && matchesCategory;
    }).toList();
  }

  @override
  Future<void> addSong(Song song) async {
    final all = _readAllSync();
    final normalizedTitle = song.title.trim().toLowerCase();
    final existingIdx = all.indexWhere(
      (s) =>
          s.id == song.id ||
          (normalizedTitle.isNotEmpty && s.title.trim().toLowerCase() == normalizedTitle),
    );

    final stored = song.copyWith(isLocal: true);
    if (existingIdx >= 0) {
      all[existingIdx] = stored;
    } else {
      all.add(stored);
    }

    await _writeAll(all);
  }

  @override
  Future<void> deleteSong(String id) async {
    final all = _readAllSync();
    all.removeWhere((s) => s.id == id);
    await _writeAll(all);
  }

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {
    final normalizedTitle = title.trim().toLowerCase();
    final normalizedArtist = artist.trim().toLowerCase();
    final all = _readAllSync();
    all.removeWhere(
      (s) =>
          s.title.trim().toLowerCase() == normalizedTitle &&
          s.artist.trim().toLowerCase() == normalizedArtist,
    );
    await _writeAll(all);
  }

  @override
  Future<void> seedDummyData() async {
    final existing = _readAllSync();
    if (existing.isEmpty) {
      await _writeAll(
        DummySongData.songList.map((s) => s.copyWith(isLocal: true)).toList(),
      );
    }
  }
}
