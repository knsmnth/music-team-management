import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/dummy_song_data.dart';
import '../../data/repositories/song_repository_impl.dart';
import '../entities/song.dart';
import '../services/song_language_helper.dart';
import '../services/song_source_helper.dart';

/// StateProvider to hold current search query string
final searchQueryProvider = StateProvider<String>((ref) => '');

/// StateProvider to hold current category filter string ('All', 'Worship', 'Praise', etc.)
final selectedFilterProvider = StateProvider<String>((ref) => 'All');

/// StateProvider to hold current language filter ('All', 'Tagalog', 'Bisaya', 'English')
final selectedLanguageProvider = StateProvider<String>((ref) => 'All');

/// StateProvider to hold current source filter in Team Library ('All', 'Custom', 'Online')
final selectedSourceFilterProvider = StateProvider<String>((ref) => SongSourceHelper.filterAll);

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
  final sourceFilter = ref.watch(selectedSourceFilterProvider);
  final isOnline = ref.watch(isOnlineSearchProvider);

  if (isOnline) {
    return await repository.searchOnlineCatalog(query, language: language);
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

    final matchesSource = sourceFilter == SongSourceHelper.filterAll ||
        SongSourceHelper.label(song).toLowerCase() == sourceFilter.toLowerCase();

    return matchesQuery && matchesCategory && matchesLanguage && matchesSource;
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
  final String selectedLanguage;
  final String? errorMessage;

  const OnlineSongsPaginationState({
    this.songs = const [],
    this.currentPage = 1,
    this.hasMore = true,
    this.isLoadingFirstPage = false,
    this.isLoadingMore = false,
    this.selectedLetter,
    this.searchQuery = '',
    this.selectedLanguage = 'All',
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
    String? selectedLanguage,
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
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      errorMessage: errorMessage,
    );
  }
}

/// StateNotifier handling debounced searching, language filtering, infinite scrolling, and A-Z indexing
class OnlineSongsPaginationNotifier extends StateNotifier<OnlineSongsPaginationState> {
  final SongRepository repository;

  OnlineSongsPaginationNotifier(
    this.repository, {
    String initialLanguage = 'All',
    String initialQuery = '',
  }) : super(
          OnlineSongsPaginationState(
            selectedLanguage: initialLanguage,
            searchQuery: initialQuery,
          ),
        ) {
    fetchFirstPage(query: initialQuery, language: initialLanguage);
  }

  Future<void> fetchFirstPage({String? query, String? language}) async {
    final effectiveQuery = query ?? state.searchQuery;
    final effectiveLanguage = language ?? state.selectedLanguage;

    state = state.copyWith(
      isLoadingFirstPage: true,
      errorMessage: null,
      searchQuery: effectiveQuery,
      selectedLanguage: effectiveLanguage,
    );

    try {
      final results = await repository.searchOnlineCatalog(
        effectiveQuery,
        page: 1,
        limit: 60,
        language: effectiveLanguage,
      );

      state = state.copyWith(
        songs: results,
        currentPage: 1,
        hasMore: results.length >= 60,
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
        limit: 60,
        language: state.selectedLanguage,
      );

      final existingKeys = state.songs
          .map((s) => '${s.title.toLowerCase().trim()}_${s.artist.toLowerCase().trim()}')
          .toSet();

      final deduplicatedNew = newResults.where((s) =>
          !existingKeys.contains('${s.title.toLowerCase().trim()}_${s.artist.toLowerCase().trim()}')).toList();

      state = state.copyWith(
        songs: [...state.songs, ...deduplicatedNew],
        currentPage: nextPage,
        hasMore: newResults.length >= 60,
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

  void setSearchQuery(String query, {String? language}) {
    fetchFirstPage(query: query, language: language);
  }

  void setLanguage(String language) {
    fetchFirstPage(language: language);
  }

  Future<void> refresh() async {
    await fetchFirstPage();
  }
}

final onlineSongsPaginationProvider =
    StateNotifierProvider<OnlineSongsPaginationNotifier, OnlineSongsPaginationState>((ref) {
  ref.watch(libraryRefreshTriggerProvider);
  final repository = ref.watch(songRepositoryProvider);
  final initialLanguage = ref.read(selectedLanguageProvider);
  final initialQuery = ref.read(searchQueryProvider);
  return OnlineSongsPaginationNotifier(
    repository,
    initialLanguage: initialLanguage,
    initialQuery: initialQuery,
  );
});

/// Live song counts per language in the user's Local Library (respecting current search query)
final localLanguageCountsProvider = Provider<Map<String, int>>((ref) {
  final songs = ref.watch(allSongsProvider).value ?? const <Song>[];
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();

  final counts = <String, int>{
    'All': 0,
    SongLanguageHelper.tagalog: 0,
    SongLanguageHelper.bisaya: 0,
    SongLanguageHelper.english: 0,
  };

  for (final song in songs) {
    final matchesQuery = query.isEmpty ||
        song.title.toLowerCase().contains(query) ||
        song.artist.toLowerCase().contains(query) ||
        (song.genre != null && song.genre!.toLowerCase().contains(query));
    if (!matchesQuery) continue;

    counts['All'] = (counts['All'] ?? 0) + 1;
    final lang = SongLanguageHelper.resolveLanguage(song);
    counts[lang] = (counts[lang] ?? 0) + 1;
  }

  return counts;
});

/// Live song counts per language for Online Search (curated catalog + active search results)
final onlineLanguageCountsProvider = Provider<Map<String, int>>((ref) {
  final repository = ref.watch(songRepositoryProvider);
  final query = ref.watch(searchQueryProvider);
  final paginationState = ref.watch(onlineSongsPaginationProvider);

  final counts = Map<String, int>.from(
    repository.getOnlineCatalogLanguageCounts(query: query),
  );

  // If live LRCLIB results expanded the currently selected language count, reflect that
  final activeLang = paginationState.selectedLanguage;
  if (!paginationState.isLoadingFirstPage && paginationState.songs.isNotEmpty) {
    if (activeLang == 'All') {
      if (paginationState.songs.length > (counts['All'] ?? 0)) {
        counts['All'] = paginationState.songs.length;
      }
    } else if (paginationState.songs.length > (counts[activeLang] ?? 0)) {
      final delta = paginationState.songs.length - (counts[activeLang] ?? 0);
      counts[activeLang] = paginationState.songs.length;
      counts['All'] = (counts['All'] ?? 0) + delta;
    }
  }

  return counts;
});
