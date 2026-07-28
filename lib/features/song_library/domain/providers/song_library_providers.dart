import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../entities/song.dart';

/// StateProvider to hold current search query string
final searchQueryProvider = StateProvider<String>((ref) => '');

/// StateProvider to hold current category filter string ('All', 'Worship', 'Praise', etc.)
final selectedFilterProvider = StateProvider<String>((ref) => 'All');

/// StateProvider to toggle online API search mode
final isOnlineSearchProvider = StateProvider<bool>((ref) => false);

/// FutureProvider pulling dynamic filtered songs from Isar + Dio via SongRepository
final filteredSongsProvider = FutureProvider<List<Song>>((ref) async {
  final repository = ref.watch(songRepositoryProvider);
  final query = ref.watch(searchQueryProvider);
  final category = ref.watch(selectedFilterProvider);
  final includeOnline = ref.watch(isOnlineSearchProvider);

  return await repository.searchSongs(
    query,
    category,
    includeOnline: includeOnline,
  );
});
