import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/song.dart';
import '../datasources/local_song_data_source.dart';
import '../datasources/music_metadata_remote_data_source.dart';
import '../datasources/supabase_song_data_source.dart';
import '../dummy_song_data.dart';
import '../models/song_collection.dart';
import '../models/song_model.dart';

abstract class SongRepository {
  Future<List<Song>> getAllSongs();
  Future<List<Song>> searchSongs(String query, String category, {bool includeOnline = false});
  Future<List<Song>> searchOnlineCatalog(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
  });
  Future<Song> addSongToLibrary(Song song);
  Future<void> removeSongFromLibrary(String songId);
  Future<void> removeSongFromLibraryBySong(Song song);
  Future<void> seedDummyData();
  Future<bool> isSongInLibrary(String title, String artist);
}

class SongRepositoryImpl implements SongRepository {
  final LocalSongDataSource localDataSource;
  final MusicMetadataRemoteDataSource musicMetadataRemoteDataSource;
  final SupabaseSongDataSource supabaseDataSource;

  SongRepositoryImpl({
    required this.localDataSource,
    required this.musicMetadataRemoteDataSource,
    required this.supabaseDataSource,
  });

  @override
  Future<List<Song>> getAllSongs() async {
    // 1. Fetch from local Isar cache
    final localCollections = await localDataSource.getAllSongs();
    final localSongs = localCollections.map((c) => c.toDomain().copyWith(isLocal: true)).toList();

    // 2. Fetch from Supabase remote library in the background or combine
    try {
      final remoteSupabaseSongs = await supabaseDataSource.getSongs();
      final localTitles = localSongs.map((s) => s.title.toLowerCase().trim()).toSet();

      for (final remote in remoteSupabaseSongs) {
        if (!localTitles.contains(remote.title.toLowerCase().trim())) {
          // Cache into local Isar
          await localDataSource.addSong(SongCollection.fromDomain(remote));
          localSongs.add(remote.copyWith(isLocal: true));
        }
      }
    } catch (e) {
      debugPrint('[SongRepository] Offline fallback for getAllSongs: $e');
    }

    return localSongs;
  }

  @override
  Future<List<Song>> searchSongs(
    String query,
    String category, {
    bool includeOnline = false,
  }) async {
    // 1. Query local Isar
    final localCollections = await localDataSource.searchSongs(query, category);
    final localSongs = localCollections.map((c) => c.toDomain().copyWith(isLocal: true)).toList();

    // 2. Query online music APIs if requested or if local is empty and query is provided
    List<Song> onlineResults = [];
    if (includeOnline || (localSongs.isEmpty && query.trim().isNotEmpty)) {
      try {
        final onlineModels = await musicMetadataRemoteDataSource.searchOnlineSongs(query);
        final localTitles = localSongs.map((s) => s.title.toLowerCase().trim()).toSet();

        onlineResults = onlineModels
            .where((s) => !localTitles.contains(s.title.toLowerCase().trim()))
            .map((s) => s.copyWith(isLocal: false))
            .toList();
      } catch (e) {
        debugPrint('[SongRepository] Online search error: $e');
      }
    }

    return [...localSongs, ...onlineResults];
  }

  @override
  Future<List<Song>> searchOnlineCatalog(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
  }) async {
    final models = await musicMetadataRemoteDataSource.searchOnlineSongs(
      query,
      page: page,
      limit: limit,
      startsWith: startsWith,
    );
    final localSongs = await localDataSource.getAllSongs();
    final localTitles = localSongs.map((s) => s.title.toLowerCase().trim()).toSet();

    return models.map((model) {
      final inLibrary = localTitles.contains(model.title.toLowerCase().trim());
      return model.copyWith(isLocal: inLibrary);
    }).toList();
  }

  @override
  Future<Song> addSongToLibrary(Song song) async {
    final localSong = song.copyWith(isLocal: true);

    // 1. Persist to Supabase if connected
    Song persistedSong = localSong;
    try {
      final savedRemote = await supabaseDataSource.saveSong(SongModel.fromEntity(localSong));
      persistedSong = savedRemote.copyWith(isLocal: true);
    } catch (e) {
      debugPrint('[SongRepository] Remote saveSong error: $e');
    }

    // 2. Persist to local Isar database (with the generated Supabase remoteId if created)
    final collection = SongCollection.fromDomain(persistedSong);
    await localDataSource.addSong(collection);

    return persistedSong;
  }

  @override
  Future<void> removeSongFromLibrary(String songId) async {
    try {
      await supabaseDataSource.deleteSong(songId);
    } catch (e) {
      debugPrint('[SongRepository] Remote deleteSong error: $e');
    }
    await localDataSource.deleteSong(songId);
  }

  @override
  Future<void> removeSongFromLibraryBySong(Song song) async {
    try {
      await supabaseDataSource.deleteSong(song.id);
    } catch (e) {
      debugPrint('[SongRepository] Remote deleteSongBySong error: $e');
    }
    await localDataSource.deleteSong(song.id);
    await localDataSource.deleteSongByTitleAndArtist(song.title, song.artist);
  }

  @override
  Future<bool> isSongInLibrary(String title, String artist) async {
    final allSongs = await localDataSource.getAllSongs();
    return allSongs.any((s) =>
        s.title.toLowerCase().trim() == title.toLowerCase().trim() &&
        s.artist.toLowerCase().trim() == artist.toLowerCase().trim());
  }

  @override
  Future<void> seedDummyData() async {
    await localDataSource.seedDummyData();
    try {
      final remoteSongs = await supabaseDataSource.getSongs();
      if (remoteSongs.isEmpty) {
        for (final dummy in DummySongData.songList) {
          await supabaseDataSource.saveSong(SongModel.fromEntity(dummy));
        }
      }
    } catch (e) {
      debugPrint('[SongRepository] Supabase dummy seed skipped: $e');
    }
  }
}

final songRepositoryProvider = Provider<SongRepository>((ref) {
  final localDataSource = ref.watch(localSongDataSourceProvider);
  final musicMetadataRemote = ref.watch(musicMetadataRemoteDataSourceProvider);
  final supabaseDataSource = ref.watch(supabaseSongDataSourceProvider);

  return SongRepositoryImpl(
    localDataSource: localDataSource,
    musicMetadataRemoteDataSource: musicMetadataRemote,
    supabaseDataSource: supabaseDataSource,
  );
});
