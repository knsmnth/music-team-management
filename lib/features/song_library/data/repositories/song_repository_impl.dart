import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/config/supabase_config.dart';
import '../../../../core/utils/uuid_helper.dart';
import '../../domain/entities/song.dart';
import '../../domain/services/song_artwork_helper.dart';
import '../../domain/services/song_youtube_helper.dart';
import '../datasources/local_song_data_source.dart';
import '../datasources/music_metadata_remote_data_source.dart';
import '../datasources/supabase_song_data_source.dart';
import '../models/song_model.dart';

class SongSaveResult {
  final Song song;
  final bool syncedToCloud;
  final String? syncError;

  const SongSaveResult({
    required this.song,
    required this.syncedToCloud,
    this.syncError,
  });
}

abstract class SongRepository {
  Future<List<Song>> getAllSongs();
  Future<List<Song>> searchSongs(String query, String category, {bool includeOnline = false});
  Future<List<Song>> searchOnlineCatalog(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  });
  Map<String, int> getOnlineCatalogLanguageCounts({String query = ''});
  Future<Song> addSongToLibrary(Song song);
  Future<SongSaveResult> addSongToLibraryWithStatus(Song song);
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

  Future<List<Song>> _enrichLocalSongs(List<Song> songs) async {
    final enriched = <Song>[];
    for (final s in songs) {
      final domain = s.copyWith(isLocal: true);
      final resolvedUrl = SongArtworkHelper.resolveCoverUrl(domain);
      if (domain.thumbnailUrl == null ||
          domain.thumbnailUrl!.trim().isEmpty ||
          domain.thumbnailUrl != resolvedUrl) {
        final updated = domain.copyWith(thumbnailUrl: resolvedUrl);
        await localDataSource.addSong(updated);
        enriched.add(updated);
      } else {
        enriched.add(domain);
      }
    }
    return enriched;
  }

  static const Set<String> _starterDummyIds = {
    'song_001',
    'song_002',
    'song_003',
    'song_004',
  };

  Song? _findMatchingSong(
    List<Song> songs,
    Song target, {
    String? secondaryId,
  }) {
    final normalizedTitle = target.title.toLowerCase().trim();
    final deterministicId = target.id.startsWith('custom_')
        ? UuidHelper.deterministicUuid(target.id)
        : null;

    for (final s in songs) {
      if (s.id == target.id ||
          (secondaryId != null && s.id == secondaryId) ||
          (deterministicId != null && s.id == deterministicId)) {
        return s;
      }
    }
    for (final s in songs) {
      if (s.title.toLowerCase().trim() == normalizedTitle) {
        return s;
      }
    }
    return null;
  }

  @override
  Future<List<Song>> getAllSongs() async {
    // 1. Fetch from local cache and backfill any missing cover artwork in place
    final rawLocalSongs = await localDataSource.getAllSongs();
    final localSongs = await _enrichLocalSongs(rawLocalSongs);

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
        final existing = _findMatchingSong(localSongs, enrichedRemote);

        if (existing == null) {
          await localDataSource.addSong(enrichedRemote);
          localSongs.add(enrichedRemote);
        } else {
          final remoteIsNewer = enrichedRemote.updatedAt.isAfter(existing.updatedAt);
          final needsRemoteIdUpdate =
              UuidHelper.isValidUuid(enrichedRemote.id) &&
              existing.id != enrichedRemote.id;

          if (remoteIsNewer || needsRemoteIdUpdate) {
            final previousId = existing.id;
            final updatedDomain = (remoteIsNewer
                    ? enrichedRemote
                    : existing.copyWith(id: enrichedRemote.id))
                .copyWith(isLocal: true);

            await localDataSource.addSong(updatedDomain);
            final idx = localSongs.indexWhere(
              (s) =>
                  s.id == previousId ||
                  s.title.toLowerCase().trim() ==
                      enrichedRemote.title.toLowerCase().trim(),
            );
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

      // 3a. Reconcile remote deletions: remove any locally cached synced song
      // whose Supabase UUID no longer exists on the server.
      final staleLocalIds = <String>[];
      for (final s in localSongs) {
        if (UuidHelper.isValidUuid(s.id) && !remoteIds.contains(s.id)) {
          staleLocalIds.add(s.id);
        }
      }
      for (final staleId in staleLocalIds) {
        await localDataSource.deleteSong(staleId);
        localSongs.removeWhere((s) => s.id == staleId);
      }

      for (var i = 0; i < localSongs.length; i++) {
        final s = localSongs[i];
        final isCustomUnsynced = s.id.startsWith('custom_') &&
            !_starterDummyIds.contains(s.id) &&
            !remoteIds.contains(UuidHelper.deterministicUuid(s.id)) &&
            !remoteTitles.contains(s.title.toLowerCase().trim());

        if (isCustomUnsynced) {
          final domain = s.copyWith(isLocal: true);
          try {
            final savedRemote =
                await supabaseDataSource.saveSong(SongModel.fromEntity(domain));
            if (UuidHelper.isValidUuid(savedRemote.id)) {
              final updated = domain.copyWith(id: savedRemote.id, isLocal: true);
              await localDataSource.addSong(updated);
              localSongs[i] = updated;
            }
          } catch (e) {
            debugPrint(
              '[SongRepository] Failed to retry upload for "${domain.title}": $e',
            );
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
    // 1. Query local cache and ensure every returned song has resolved cover artwork
    final rawLocalSongs = await localDataSource.searchSongs(query, category);
    final localSongs = await _enrichLocalSongs(rawLocalSongs);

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
    String? language,
  }) async {
    final models = await musicMetadataRemoteDataSource.searchOnlineSongs(
      query,
      page: page,
      limit: limit,
      startsWith: startsWith,
      language: language,
    );
    final localSongs = await localDataSource.getAllSongs();

    return models.map((model) {
      final localMatch = SongYoutubeHelper.findLibraryMatch(model, localSongs);
      final inLibrary = localMatch != null;
      var resolved = model.copyWith(isLocal: inLibrary);
      if (localMatch != null) {
        final localLinks = SongYoutubeHelper.extractLinks(localMatch);
        if (localLinks.isNotEmpty) {
          resolved = SongYoutubeHelper.withLinks(resolved, localLinks);
        }
      }
      return resolved;
    }).toList();
  }

  @override
  Map<String, int> getOnlineCatalogLanguageCounts({String query = ''}) {
    return musicMetadataRemoteDataSource.getCuratedLanguageCounts(query: query);
  }

  @override
  Future<Song> addSongToLibrary(Song song) async {
    final result = await addSongToLibraryWithStatus(song);
    return result.song;
  }

  String _formatSyncError(Object error) {
    final msg = error.toString().toLowerCase();
    if (msg.contains('auth_session_missing') ||
        msg.contains('jwt') ||
        msg.contains('401')) {
      return 'Session expired — please sign out and sign in again.';
    }
    if (msg.contains('timeoutexception') || msg.contains('timed out')) {
      return 'Connection timed out — check your internet and try again.';
    }
    if (msg.contains('42501') ||
        msg.contains('row-level security') ||
        msg.contains('permission denied') ||
        msg.contains('403')) {
      return 'Permission denied by server (RLS policy).';
    }
    return 'Could not reach Team Library server.';
  }

  @override
  Future<SongSaveResult> addSongToLibraryWithStatus(Song song) async {
    final localSong = song.copyWith(
      isLocal: true,
      thumbnailUrl: SongArtworkHelper.resolveCoverUrl(song),
    );

    // 1. Persist to Supabase if connected
    Song persistedSong = localSong;
    bool syncedToCloud = false;
    String? syncError;
    try {
      final savedRemote = await supabaseDataSource
          .saveSong(SongModel.fromEntity(localSong))
          .timeout(SupabaseConfig.writeTimeout);
      persistedSong = savedRemote.copyWith(
        isLocal: true,
        thumbnailUrl: SongArtworkHelper.resolveCoverUrl(savedRemote),
      );
      syncedToCloud = true;
    } catch (e) {
      debugPrint('[SongRepository] Remote saveSong error: $e');
      syncError = _formatSyncError(e);
    }

    // 2. Persist in-place to local cache
    await localDataSource.addSong(persistedSong);
    return SongSaveResult(
      song: persistedSong,
      syncedToCloud: syncedToCloud,
      syncError: syncError,
    );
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
    // Seed local storage only so cold start never blocks on Supabase network calls.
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
