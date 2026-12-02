import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/dummy_song_data.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../entities/song.dart';
import '../services/song_language_helper.dart';

/// StateProvider to hold current search query string
final searchQueryProvider = StateProvider<String>((ref) => '');

/// StateProvider to hold current category filter string ('All', 'Worship', 'Praise', etc.)
final selectedFilterProvider = StateProvider<String>((ref) => 'All');

/// StateProvider to hold current language filter ('All', 'Tagalog', 'Bisaya', 'English')
final selectedLanguageProvider = StateProvider<String>((ref) => 'All');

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

/// FutureProvider pulling dynamic filtered songs from synced Isar + Supabase via allSongsProvider
final filteredSongsProvider = FutureProvider<List<Song>>((ref) async {
  final repository = ref.watch(songRepositoryProvider);
  final query = ref.watch(searchQueryProvider);
  final category = ref.watch(selectedFilterProvider);
  final language = ref.watch(selectedLanguageProvider);
  final isOnline = ref.watch(isOnlineSearchProvider);

  if (isOnline) {
    return await repository.searchOnlineCatalog(query);
  }

  final allSongs = await ref.watch(allSongsProvider.future);
  final cleanQuery = query.trim().toLowerCase();

  final results = allSongs.where((song) {
    final matchesQuery = cleanQuery.isEmpty ||
        song.title.toLowerCase().contains(cleanQuery) ||
        song.artist.toLowerCase().contains(cleanQuery) ||
        (song.genre != null && song.genre!.toLowerCase().contains(cleanQuery));

    final matchesCategory = category == 'All' ||
        (song.genre != null &&
            song.genre!.toLowerCase() == category.toLowerCase());

    final resolvedLang = SongLanguageHelper.resolveLanguage(song);
    final matchesLanguage = language == 'All' ||
        resolvedLang.toLowerCase() == language.toLowerCase();

    return matchesQuery && matchesCategory && matchesLanguage;
  }).toList();

  results.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  return results;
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

/// State model for High-Performance Online Song Infinite Scroll Pagination
@immutable
class OnlineSongsPaginationState {
  final List<Song> songs;
  final int currentPage;
  final bool hasMore;
  final bool isLoadingFirstPage;
  final bool isLoadingMore;
  final String? selectedLetter;
  final String searchQuery;
  final String? errorMessage;

  const OnlineSongsPaginationState({
    this.songs = const [],
    this.currentPage = 1,
    this.hasMore = true,
    this.isLoadingFirstPage = false,
    this.isLoadingMore = false,
    this.selectedLetter,
    this.searchQuery = '',
    this.errorMessage,
  });

  OnlineSongsPaginationState copyWith({
    List<Song>? songs,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingFirstPage,
    bool? isLoadingMore,
    String? selectedLetter,
    String? searchQuery,
    String? errorMessage,
  }) {
    return OnlineSongsPaginationState(
      songs: songs ?? this.songs,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingFirstPage: isLoadingFirstPage ?? this.isLoadingFirstPage,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      selectedLetter: selectedLetter != null
          ? (selectedLetter.isEmpty ? null : selectedLetter)
          : this.selectedLetter,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage,
    );
  }
}

/// StateNotifier handling debounced searching, infinite scrolling, and A-Z alphabet filtering
class OnlineSongsPaginationNotifier extends StateNotifier<OnlineSongsPaginationState> {
  final SongRepository repository;

  OnlineSongsPaginationNotifier(this.repository) : super(const OnlineSongsPaginationState()) {
    fetchFirstPage();
  }

  Future<void> fetchFirstPage({String? query}) async {
    final effectiveQuery = query ?? state.searchQuery;

    state = state.copyWith(
      isLoadingFirstPage: true,
      errorMessage: null,
      searchQuery: effectiveQuery,
    );

    try {
      final results = await repository.searchOnlineCatalog(
        effectiveQuery,
        page: 1,
        limit: 50,
      );

      state = state.copyWith(
        songs: results,
        currentPage: 1,
        hasMore: results.length >= 50,
        isLoadingFirstPage: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingFirstPage: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> fetchNextPage() async {
    if (state.isLoadingMore || state.isLoadingFirstPage || !state.hasMore) {
      return;
    }

    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final newResults = await repository.searchOnlineCatalog(
        state.searchQuery,
        page: nextPage,
        limit: 50,
      );

      final existingKeys = state.songs
          .map((s) => '${s.title.toLowerCase().trim()}_${s.artist.toLowerCase().trim()}')
          .toSet();

      final deduplicatedNew = newResults.where((s) =>
          !existingKeys.contains('${s.title.toLowerCase().trim()}_${s.artist.toLowerCase().trim()}')).toList();

      state = state.copyWith(
        songs: [...state.songs, ...deduplicatedNew],
        currentPage: nextPage,
        hasMore: newResults.length >= 50,
        isLoadingMore: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString(),
      );
    }
  }

  void selectLetter(String? letter) {
    state = state.copyWith(selectedLetter: letter);
  }

  void setSearchQuery(String query) {
    fetchFirstPage(query: query);
  }

  Future<void> refresh() async {
    await fetchFirstPage();
  }
}

final onlineSongsPaginationProvider =
    StateNotifierProvider<OnlineSongsPaginationNotifier, OnlineSongsPaginationState>((ref) {
  ref.watch(libraryRefreshTriggerProvider);
  final repository = ref.watch(songRepositoryProvider);
  return OnlineSongsPaginationNotifier(repository);
});
