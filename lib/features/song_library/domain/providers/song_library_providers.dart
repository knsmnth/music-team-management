import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/dummy_song_data.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../entities/song.dart';

/// StateProvider to hold current search query string
final searchQueryProvider = StateProvider<String>((ref) => '');

/// StateProvider to hold current category filter string ('All', 'Worship', 'Praise', etc.)
final selectedFilterProvider = StateProvider<String>((ref) => 'All');

/// StateProvider to toggle online API search mode
final isOnlineSearchProvider = StateProvider<bool>((ref) => false);

/// StateProvider for trigger/refreshing library state
final libraryRefreshTriggerProvider = StateProvider<int>((ref) => 0);

/// Provider pulling all songs in library
final allSongsProvider = FutureProvider<List<Song>>((ref) async {
  ref.watch(libraryRefreshTriggerProvider);
  final repository = ref.watch(songRepositoryProvider);
  final songs = await repository.getAllSongs();
  if (songs.isNotEmpty) return songs;
  return DummySongData.songList;
});

/// FutureProvider pulling dynamic filtered songs from Isar + Supabase via SongRepository
final filteredSongsProvider = FutureProvider<List<Song>>((ref) async {
  ref.watch(libraryRefreshTriggerProvider);

  final repository = ref.watch(songRepositoryProvider);
  final query = ref.watch(searchQueryProvider);
  final category = ref.watch(selectedFilterProvider);
  final isOnline = ref.watch(isOnlineSearchProvider);

  if (isOnline) {
    return await repository.searchOnlineCatalog(query);
  }

  return await repository.searchSongs(
    query,
    category,
    includeOnline: false,
  );
});

/// Checks whether a given song (by title & artist) is saved in local library
final isSongSavedProvider = FutureProvider.family<bool, Song>((ref, song) async {
  ref.watch(libraryRefreshTriggerProvider);
  final repository = ref.watch(songRepositoryProvider);
  return await repository.isSongInLibrary(song.title, song.artist);
});

/// FutureProvider to find a song by ID across local, online, and dummy sources
final songByIdProvider = FutureProvider.family<Song?, String>((ref, songId) async {
  ref.watch(libraryRefreshTriggerProvider);
  final repository = ref.watch(songRepositoryProvider);
  final allLocal = await repository.getAllSongs();

  final foundLocal = allLocal.where((s) => s.id == songId).firstOrNull;
  if (foundLocal != null) return foundLocal;

  final onlineResults = await repository.searchOnlineCatalog('');
  final foundOnline = onlineResults.where((s) => s.id == songId).firstOrNull;
  if (foundOnline != null) return foundOnline;

  return DummySongData.songList.where((s) => s.id == songId).firstOrNull;
});
