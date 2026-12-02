import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/uuid_helper.dart';
import '../../domain/entities/song.dart';
import '../../domain/services/song_artwork_helper.dart';
import '../datasources/local_song_data_source.dart';
import '../datasources/music_metadata_remote_data_source.dart';
import '../datasources/supabase_song_data_source.dart';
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

  Future<List<Song>> _enrichLocalCollections(List<SongCollection> collections) async {
    final songs = <Song>[];
    for (final c in collections) {
      final domain = c.toDomain().copyWith(isLocal: true);
      if (domain.thumbnailUrl == null || domain.thumbnailUrl!.trim().isEmpty) {
        final resolvedUrl = SongArtworkHelper.resolveCoverUrl(domain);
        c.thumbnailUrl = resolvedUrl;
        await localDataSource.addSong(c);
        songs.add(domain.copyWith(thumbnailUrl: resolvedUrl));
      } else {
        songs.add(domain);
      }
    }
    return songs;
  }

  static const Set<String> _starterDummyIds = {
    'song_001',
    'song_002',
    'song_003',
    'song_004',
  };

  void _applySongToCollection(SongCollection target, Song source) {
    target
      ..remoteId = source.id
      ..title = source.title
      ..artist = source.artist
      ..originalKey = source.originalKey
      ..bpm = source.bpm
      ..timeSignature = source.timeSignature
      ..genre = source.genre
      ..content = source.content
      ..transposeOffset = source.transposeOffset
      ..ccliNumber = source.ccliNumber
      ..youtubeUrl = source.youtubeUrl
      ..pdfUrl = source.pdfUrl
      ..thumbnailUrl = source.thumbnailUrl
      ..createdAt = source.createdAt
      ..updatedAt = source.updatedAt;
  }

  SongCollection? _findMatchingCollection(
    List<SongCollection> collections,
    Song target, {
    String? secondaryId,
  }) {
    final normalizedTitle = target.title.toLowerCase().trim();
    final deterministicId = target.id.startsWith('custom_')
        ? UuidHelper.deterministicUuid(target.id)
        : null;

    for (final c in collections) {
      if (c.remoteId == target.id ||
          c.isarId.toString() == target.id ||
          (secondaryId != null && c.remoteId == secondaryId) ||
          (deterministicId != null && c.remoteId == deterministicId)) {
        return c;
      }
    }
    for (final c in collections) {
      if (c.title.toLowerCase().trim() == normalizedTitle) {
        return c;
      }
    }
    return null;
  }

  @override
  Future<List<Song>> getAllSongs() async {
    // 1. Fetch from local Isar cache and backfill any missing cover artwork in place
    final localCollections = await localDataSource.getAllSongs();
    final localSongs = await _enrichLocalCollections(localCollections);

    // 2. Sync with Supabase (pull new/edited songs, and retry offline-created custom songs)
    try {
      final remoteSupabaseSongs = await supabaseDataSource
          .getSongs()
          .timeout(SupabaseConfig.requestTimeout);

      for (final remote in remoteSupabaseSongs) {
        final resolvedThumb = SongArtworkHelper.resolveCoverUrl(remote);
        final enrichedRemote = remote.copyWith(
          isLocal: true,
          thumbnailUrl: resolvedThumb,
        );
        final existing = _findMatchingCollection(localCollections, enrichedRemote);

        if (existing == null) {
          final newCollection = SongCollection.fromDomain(enrichedRemote);
          await localDataSource.addSong(newCollection);
          localCollections.add(newCollection);
          localSongs.add(enrichedRemote);
        } else {
          final localUpdatedAt = existing.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final remoteIsNewer = enrichedRemote.updatedAt.isAfter(localUpdatedAt);
          final needsRemoteIdUpdate =
              UuidHelper.isValidUuid(enrichedRemote.id) &&
              existing.remoteId != enrichedRemote.id;

          if (remoteIsNewer || needsRemoteIdUpdate) {
            final previousId = existing.remoteId;
            if (remoteIsNewer) {
              _applySongToCollection(existing, enrichedRemote);
            } else {
              existing.remoteId = enrichedRemote.id;
            }
            await localDataSource.addSong(existing);
            final idx = localSongs.indexWhere(
              (s) =>
                  s.id == previousId ||
                  s.id == existing.isarId.toString() ||
                  s.title.toLowerCase().trim() ==
                      enrichedRemote.title.toLowerCase().trim(),
            );
            final updatedDomain = existing.toDomain().copyWith(isLocal: true);
            if (idx >= 0) {
              localSongs[idx] = updatedDomain;
            }
          }
        }
      }

      // 3. Retry uploading unsynced user-created custom songs that failed while offline
      final remoteIds = remoteSupabaseSongs.map((s) => s.id).toSet();
      final remoteTitles =
          remoteSupabaseSongs.map((s) => s.title.toLowerCase().trim()).toSet();

      for (final c in localCollections) {
        final isCustomUnsynced = c.remoteId.startsWith('custom_') &&
            !_starterDummyIds.contains(c.remoteId) &&
            !remoteIds.contains(UuidHelper.deterministicUuid(c.remoteId)) &&
            !remoteTitles.contains(c.title.toLowerCase().trim());

        if (isCustomUnsynced) {
          final domain = c.toDomain().copyWith(isLocal: true);
          final savedRemote =
              await supabaseDataSource.saveSong(SongModel.fromEntity(domain));
          if (UuidHelper.isValidUuid(savedRemote.id)) {
            c.remoteId = savedRemote.id;
            await localDataSource.addSong(c);
            final idx = localSongs.indexWhere((s) => s.id == domain.id);
            if (idx >= 0) {
              localSongs[idx] = c.toDomain().copyWith(isLocal: true);
            }
          }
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
    // 1. Query local Isar and ensure every returned song has resolved cover artwork
    final localCollections = await localDataSource.searchSongs(query, category);
    final localSongs = await _enrichLocalCollections(localCollections);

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
    final localSong = song.copyWith(
      isLocal: true,
      thumbnailUrl: SongArtworkHelper.resolveCoverUrl(song),
    );

    // 1. Persist to Supabase if connected
    Song persistedSong = localSong;
    try {
      final savedRemote = await supabaseDataSource
          .saveSong(SongModel.fromEntity(localSong))
          .timeout(SupabaseConfig.requestTimeout);
      persistedSong = savedRemote.copyWith(
        isLocal: true,
        thumbnailUrl: SongArtworkHelper.resolveCoverUrl(savedRemote),
      );
    } catch (e) {
      debugPrint('[SongRepository] Remote saveSong error: $e');
    }

    // 2. Persist in-place to local Isar database (avoiding duplicate rows when editing/syncing)
    final existingCollections = await localDataSource.getAllSongs();
    final existing = _findMatchingCollection(
      existingCollections,
      persistedSong,
      secondaryId: localSong.id,
    );
    if (existing != null) {
      _applySongToCollection(existing, persistedSong);
      await localDataSource.addSong(existing);
    } else {
      await localDataSource.addSong(SongCollection.fromDomain(persistedSong));
    }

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
    // Seed local Isar storage only so cold start never blocks on Supabase network calls.
    await localDataSource.seedDummyData();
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
