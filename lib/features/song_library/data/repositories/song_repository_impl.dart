import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/song.dart';
import '../datasources/local_song_data_source.dart';
import '../datasources/remote_song_data_source.dart';
import '../models/song_collection.dart';

abstract class SongRepository {
  Future<List<Song>> getAllSongs();
  Future<List<Song>> searchSongs(String query, String category, {bool includeOnline = false});
  Future<void> addSong(Song song);
  Future<void> downloadSongToLibrary(Song remoteSong);
  Future<void> seedDummyData();
}

class SongRepositoryImpl implements SongRepository {
  final LocalSongDataSource localDataSource;
  final RemoteSongDataSource remoteDataSource;

  SongRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
  });

  @override
  Future<List<Song>> getAllSongs() async {
    final collections = await localDataSource.getAllSongs();
    return collections.map((c) => c.toDomain().copyWith(isLocal: true)).toList();
  }

  @override
  Future<List<Song>> searchSongs(
    String query,
    String category, {
    bool includeOnline = false,
  }) async {
    // 1. Fetch local matching songs from Isar
    final localCollections = await localDataSource.searchSongs(query, category);
    final localSongs = localCollections.map((c) => c.toDomain().copyWith(isLocal: true)).toList();

    // 2. Fetch remote online songs if explicitly requested or if local results are empty
    List<Song> remoteSongs = [];
    if (includeOnline || (localSongs.isEmpty && query.trim().isNotEmpty)) {
      try {
        final remoteModels = await remoteDataSource.searchOnlineSongs(query);
        final localTitles = localSongs.map((s) => s.title.toLowerCase()).toSet();

        // Tag remote songs as non-local and filter out any duplicates already stored locally
        remoteSongs = remoteModels
            .where((s) => !localTitles.contains(s.title.toLowerCase()))
            .map((s) => s.copyWith(isLocal: false))
            .toList();
      } catch (_) {
        // Fallback gracefully to local results on network failure
      }
    }

    return [...localSongs, ...remoteSongs];
  }

  @override
  Future<void> addSong(Song song) async {
    final collection = SongCollection.fromDomain(song);
    await localDataSource.addSong(collection);
  }

  @override
  Future<void> downloadSongToLibrary(Song remoteSong) async {
    final localSong = remoteSong.copyWith(isLocal: true);
    final collection = SongCollection.fromDomain(localSong);
    await localDataSource.addSong(collection);
  }

  @override
  Future<void> seedDummyData() async {
    await localDataSource.seedDummyData();
  }
}

final songRepositoryProvider = Provider<SongRepository>((ref) {
  final localDataSource = ref.watch(localSongDataSourceProvider);
  final remoteDataSource = ref.watch(remoteSongDataSourceProvider);
  return SongRepositoryImpl(
    localDataSource: localDataSource,
    remoteDataSource: remoteDataSource,
  );
});
