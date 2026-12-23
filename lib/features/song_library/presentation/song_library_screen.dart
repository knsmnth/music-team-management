import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/services/song_language_helper.dart';
import '../domain/services/song_source_helper.dart';
import '../domain/services/song_youtube_helper.dart';
import 'widgets/alphabet_scroll_indexer.dart';
import 'widgets/song_cover_image.dart';

class SongLibraryScreen extends ConsumerStatefulWidget {
  const SongLibraryScreen({super.key});

  @override
  ConsumerState<SongLibraryScreen> createState() => _SongLibraryScreenState();
}

class _SongLibraryScreenState extends ConsumerState<SongLibraryScreen> {
  static const int _alphabetRailMinSongs = 8;
  static const double _scrollableHeaderApproxHeight = 128.0;
  static const double _songCardApproxExtent = 96.0;

  late final ScrollController _onlineScrollController;
  late final ScrollController _localScrollController;
  String? _selectedLocalLetter;
  bool _isDeleteMode = false;
  final Set<String> _selectedDeleteIds = {};

  @override
  void initState() {
    super.initState();
    _onlineScrollController = ScrollController();
    _localScrollController = ScrollController();
    _onlineScrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _onlineScrollController.removeListener(_onScroll);
    _onlineScrollController.dispose();
    _localScrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_onlineScrollController.hasClients) {
      final maxScroll = _onlineScrollController.position.maxScrollExtent;
      final currentScroll = _onlineScrollController.position.pixels;
      if (maxScroll - currentScroll <= 250) {
        ref.read(onlineSongsPaginationProvider.notifier).fetchNextPage();
      }
    }
  }

  void _scrollToLetter(
    String letter,
    List<Song> songs,
    ScrollController controller, {
    int columns = 1,
  }) {
    if (songs.isEmpty || !controller.hasClients) return;

    final targetChar = letter.toUpperCase();
    int targetIndex = -1;

    for (int i = 0; i < songs.length; i++) {
      final title = songs[i].title.trim().toUpperCase();
      if (title.isEmpty) continue;

      if (targetChar == '#') {
        final firstChar = title[0];
        if (RegExp(r'^[0-9!@#\$%^&*()_\-+=]|\s').hasMatch(firstChar)) {
          targetIndex = i;
          break;
        }
      } else if (title.startsWith(targetChar)) {
        targetIndex = i;
        break;
      }
    }

    if (targetIndex == -1 && targetChar != '#') {
      for (int i = 0; i < songs.length; i++) {
        final title = songs[i].title.trim().toUpperCase();
        if (title.isNotEmpty && title.compareTo(targetChar) >= 0) {
          targetIndex = i;
          break;
        }
      }
    }

    if (targetIndex != -1) {
      final rowIndex = columns > 1 ? (targetIndex ~/ columns) : targetIndex;
      final rowExtent = columns > 1 ? 110.0 : _songCardApproxExtent;
      final rawOffset = _scrollableHeaderApproxHeight + (rowIndex * rowExtent);
      final targetOffset =
          rawOffset.clamp(0.0, controller.position.maxScrollExtent);
      controller.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleLanguage(String language, bool isOnlineSearch) {
    final current = ref.read(selectedLanguageProvider);
    final nextLanguage =
        current.toLowerCase() == language.toLowerCase() ? 'All' : language;
    ref.read(selectedLanguageProvider.notifier).state = nextLanguage;
    if (isOnlineSearch) {
      ref.read(onlineSongsPaginationProvider.notifier).setLanguage(nextLanguage);
    }
  }

  Future<void> _handleAddSongToLibrary(BuildContext context, Song song) async {
    final repo = ref.read(songRepositoryProvider);
    final result = await repo.addSongToLibraryWithStatus(song);
    ref.read(libraryRefreshTriggerProvider.notifier).state++;
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.syncedToCloud
                ? 'Saved "${song.title}" to Team Library!'
                : 'Saved "${song.title}" locally only — ${result.syncError ?? 'cloud sync failed.'}',
          ),
          backgroundColor: result.syncedToCloud
              ? const Color(0xFF059669)
              : const Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: result.syncedToCloud ? 2 : 4),
        ),
      );
    }
  }

  Future<void> _confirmDeleteSelected(
    BuildContext context,
    List<Song> visibleSongs,
  ) async {
    final selectedSongs = visibleSongs
        .where((s) => _selectedDeleteIds.contains(s.id))
        .toList();
    if (selectedSongs.isEmpty) return;

    final count = selectedSongs.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.dangerColor(dialogContext),
              size: 24,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Delete $count ${count == 1 ? 'Song' : 'Songs'}',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 17,
                  color: AppTheme.primaryTextColor(dialogContext),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          count == 1
              ? 'Are you sure you want to remove "${selectedSongs.first.title}" from your saved song library?'
              : 'Are you sure you want to remove $count selected songs from your saved song library?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.secondaryTextColor(dialogContext),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(songRepositoryProvider);
      for (final song in selectedSongs) {
        await repo.removeSongFromLibraryBySong(song);
      }
      if (mounted) {
        setState(() {
          _isDeleteMode = false;
          _selectedDeleteIds.clear();
        });
      }
      ref.read(libraryRefreshTriggerProvider.notifier).state++;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.delete_sweep_rounded,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    count == 1
                        ? 'Removed "${selectedSongs.first.title}" from Song Library.'
                        : 'Removed $count songs from Song Library.',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _toggleSongSelection(Song song) {
    setState(() {
      if (_selectedDeleteIds.contains(song.id)) {
        _selectedDeleteIds.remove(song.id);
      } else {
        _selectedDeleteIds.add(song.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(searchQueryProvider);
    final selectedLanguage = ref.watch(selectedLanguageProvider);
    final isOnlineSearch = ref.watch(isOnlineSearchProvider);
    final currentUser = ref.watch(authProvider);
    final canManageSongs = currentUser?.canAddSongs ?? false;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isWideToolbar = width >= ResponsiveBreakpoints.splitMedium;
            final columns = ResponsiveBreakpoints.columnsForWidth(
              width,
              twoColMinWidth: 640,
              threeColMinWidth: 1080,
              maxColumns: 3,
            );

            void handleModeChanged(bool isOnline) {
              if (isOnline && _isDeleteMode) {
                setState(() {
                  _isDeleteMode = false;
                  _selectedDeleteIds.clear();
                });
              }
              ref.read(isOnlineSearchProvider.notifier).state = isOnline;
              if (isOnline) {
                ref
                    .read(onlineSongsPaginationProvider.notifier)
                    .setSearchQuery(searchQuery, language: selectedLanguage);
              }
            }

            void handleQueryChanged(String query) {
              ref.read(searchQueryProvider.notifier).state = query;
              if (isOnlineSearch) {
                ref
                    .read(onlineSongsPaginationProvider.notifier)
                    .setSearchQuery(query, language: selectedLanguage);
              }
            }

            return Column(
              children: [
                // 1. Pinned Header with MD/Admin-gated "+ New Song" and Checklist "Delete" CTA
                _LibraryHeader(
                  canManageSongs: canManageSongs,
                  showDeleteButton: canManageSongs && !isOnlineSearch,
                  isDeleteMode: _isDeleteMode,
                  onToggleDeleteMode: () {
                    setState(() {
                      _isDeleteMode = !_isDeleteMode;
                      if (!_isDeleteMode) {
                        _selectedDeleteIds.clear();
                      }
                    });
                  },
                  onCreateSong: () => context.push('/songs/new'),
                ),

                // 2 & 3. Mode Switch + Search Bar (inline row on >= 840dp, stacked below)
                ResponsiveCenter(
                  maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
                  child: isWideToolbar
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 6),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 320,
                                child: _LibraryModeSegmentedControl(
                                  isOnline: isOnlineSearch,
                                  padding: EdgeInsets.zero,
                                  onModeChanged: handleModeChanged,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: _SearchBar(
                                  initialQuery: searchQuery,
                                  padding: EdgeInsets.zero,
                                  hintText: isOnlineSearch
                                      ? 'Search online songs by title or artist...'
                                      : 'Search your saved songs...',
                                  onQueryChanged: handleQueryChanged,
                                ),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          children: [
                            _LibraryModeSegmentedControl(
                              isOnline: isOnlineSearch,
                              onModeChanged: handleModeChanged,
                            ),
                            _SearchBar(
                              initialQuery: searchQuery,
                              hintText: isOnlineSearch
                                  ? 'Search online songs by title or artist...'
                                  : 'Search your saved songs...',
                              onQueryChanged: handleQueryChanged,
                            ),
                          ],
                        ),
                ),

                // 4. Scrollable Language Filter + Song Cards / Adaptive Grid
                Expanded(
                  child: ResponsiveCenter(
                    maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
                    child: isOnlineSearch
                        ? _buildOnlineSearchListView(
                            context,
                            selectedLanguage,
                            columns: columns,
                          )
                        : _buildLocalLibraryListView(
                            context,
                            searchQuery,
                            selectedLanguage,
                            columns: columns,
                          ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFilterHeaderSliver({
    required BuildContext context,
    required String selectedLanguage,
    required bool isOnlineSearch,
    required int visibleCount,
  }) {
    final isAll = selectedLanguage == 'All';
    final songWord = visibleCount == 1 ? 'song' : 'songs';
    final summaryText = isAll
        ? 'Showing all $visibleCount $songWord'
        : 'Showing $visibleCount $selectedLanguage $songWord';

    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LanguageToggleBar(
            selectedLanguage: selectedLanguage,
            onToggle: (lang) => _toggleLanguage(lang, isOnlineSearch),
          ),
          if (!isOnlineSearch)
            _SourceFilterBar(
              selectedSource: ref.watch(selectedSourceFilterProvider),
              onSelect: (source) {
                ref.read(selectedSourceFilterProvider.notifier).state = source;
              },
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    summaryText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                ),
                if (!isAll)
                  Text(
                    'Tap again to show all',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.accentColor(context),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Builds the Online Search view with scrollable 3-language toggle, elevated cards, and smart A-Z rail
  Widget _buildOnlineSearchListView(
    BuildContext context,
    String selectedLanguage, {
    int columns = 1,
  }) {
    final paginationState = ref.watch(onlineSongsPaginationProvider);
    final canManageSongs = ref.watch(authProvider)?.canAddSongs ?? false;
    final songs = paginationState.songs;
    final showAlphabetRail = songs.length >= _alphabetRailMinSongs;
    final horizontalInset = columns > 1 ? 24.0 : 16.0;

    if (paginationState.isLoadingFirstPage) {
      return CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _LanguageToggleBar(
              selectedLanguage: selectedLanguage,
              onToggle: (lang) => _toggleLanguage(lang, true),
            ),
          ),
          const SliverFillRemaining(
            child: ShimmerListLoading(itemCount: 6),
          ),
        ],
      );
    }

    if (paginationState.errorMessage != null && songs.isEmpty) {
      return CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _LanguageToggleBar(
              selectedLanguage: selectedLanguage,
              onToggle: (lang) => _toggleLanguage(lang, true),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: AppTheme.dangerColor(context),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load online songs',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.primaryTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      paginationState.errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => ref
                          .read(onlineSongsPaginationProvider.notifier)
                          .refresh(),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (songs.isEmpty) {
      return CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _LanguageToggleBar(
              selectedLanguage: selectedLanguage,
              onToggle: (lang) => _toggleLanguage(lang, true),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: _EmptySongListState(
              query: paginationState.searchQuery,
              selectedLanguage: selectedLanguage,
              isOnlineSearch: true,
              onSwitchToOnline: () {},
              onSearchAllLanguages: () {
                ref.read(selectedLanguageProvider.notifier).state = 'All';
                ref
                    .read(onlineSongsPaginationProvider.notifier)
                    .setLanguage('All');
              },
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () =>
              ref.read(onlineSongsPaginationProvider.notifier).refresh(),
          child: CustomScrollView(
            controller: _onlineScrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              _buildFilterHeaderSliver(
                context: context,
                selectedLanguage: selectedLanguage,
                isOnlineSearch: true,
                visibleCount: songs.length,
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  horizontalInset,
                  0,
                  showAlphabetRail ? horizontalInset + 24 : horizontalInset,
                  28,
                ),
                sliver: columns > 1
                    ? SliverGrid.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          mainAxisExtent: 98,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: songs.length +
                            (paginationState.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == songs.length) {
                            return Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppTheme.accentColor(context),
                                ),
                              ),
                            );
                          }
                          final song = songs[index];
                          return _SongListItem(
                            song: song,
                            isOnlineSearch: true,
                            canManageSongs: canManageSongs,
                            onTap: () =>
                                context.push('/songs/${song.id}', extra: song),
                            onAddToLibrary: () =>
                                _handleAddSongToLibrary(context, song),
                          );
                        },
                      )
                    : SliverList.builder(
                        itemCount: songs.length +
                            (paginationState.isLoadingMore ? 1 : 0),
                        itemBuilder: (context, index) {
                          if (index == songs.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: AppTheme.accentColor(context),
                                  ),
                                ),
                              ),
                            );
                          }

                          final song = songs[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _SongListItem(
                              song: song,
                              isOnlineSearch: true,
                              canManageSongs: canManageSongs,
                              onTap: () =>
                                  context.push('/songs/${song.id}', extra: song),
                              onAddToLibrary: () =>
                                  _handleAddSongToLibrary(context, song),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        if (showAlphabetRail)
          Positioned(
            right: 4,
            top: 8,
            bottom: 12,
            child: AlphabetScrollIndexer(
              selectedLetter: paginationState.selectedLetter,
              onLetterSelected: (letter) {
                ref
                    .read(onlineSongsPaginationProvider.notifier)
                    .selectLetter(letter);
                _scrollToLetter(
                  letter,
                  songs,
                  _onlineScrollController,
                  columns: columns,
                );
              },
            ),
          ),
      ],
    );
  }

  /// Builds local Song Library view with scrollable 3-language toggle, elevated cards, and smart A-Z rail
  Widget _buildLocalLibraryListView(
    BuildContext context,
    String searchQuery,
    String selectedLanguage, {
    int columns = 1,
  }) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);
    final canManageSongs = ref.watch(authProvider)?.canAddSongs ?? false;
    final horizontalInset = columns > 1 ? 24.0 : 16.0;

    return filteredSongsAsync.when(
      data: (filteredSongs) {
        if (filteredSongs.isEmpty) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    _LanguageToggleBar(
                      selectedLanguage: selectedLanguage,
                      onToggle: (lang) => _toggleLanguage(lang, false),
                    ),
                    _SourceFilterBar(
                      selectedSource: ref.watch(selectedSourceFilterProvider),
                      onSelect: (source) {
                        ref.read(selectedSourceFilterProvider.notifier).state =
                            source;
                      },
                    ),
                  ],
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptySongListState(
                  query: searchQuery,
                  selectedLanguage: selectedLanguage,
                  isOnlineSearch: false,
                  onSwitchToOnline: () {
                    ref.read(isOnlineSearchProvider.notifier).state = true;
                    ref
                        .read(onlineSongsPaginationProvider.notifier)
                        .setSearchQuery(searchQuery, language: selectedLanguage);
                  },
                  onSearchAllLanguages: () {
                    ref.read(selectedLanguageProvider.notifier).state = 'All';
                  },
                ),
              ),
            ],
          );
        }

        final showAlphabetRail = filteredSongs.length >= _alphabetRailMinSongs;

        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: () async {
                ref.read(libraryRefreshTriggerProvider.notifier).state++;
                await ref.read(allSongsProvider.future);
              },
              child: CustomScrollView(
                controller: _localScrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  _buildFilterHeaderSliver(
                    context: context,
                    selectedLanguage: selectedLanguage,
                    isOnlineSearch: false,
                    visibleCount: filteredSongs.length,
                  ),
                  if (_isDeleteMode && canManageSongs)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalInset,
                          0,
                          horizontalInset,
                          10,
                        ),
                        child: _DeleteChecklistBar(
                          selectedCount: filteredSongs
                              .where((s) => _selectedDeleteIds.contains(s.id))
                              .length,
                          totalCount: filteredSongs.length,
                          onSelectAll: () {
                            setState(() {
                              final allSelected = filteredSongs.every(
                                (s) => _selectedDeleteIds.contains(s.id),
                              );
                              if (allSelected) {
                                _selectedDeleteIds.clear();
                              } else {
                                _selectedDeleteIds.addAll(
                                  filteredSongs.map((s) => s.id),
                                );
                              }
                            });
                          },
                          onCancel: () {
                            setState(() {
                              _isDeleteMode = false;
                              _selectedDeleteIds.clear();
                            });
                          },
                          onDeleteSelected: () =>
                              _confirmDeleteSelected(context, filteredSongs),
                        ),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      horizontalInset,
                      0,
                      showAlphabetRail ? horizontalInset + 24 : horizontalInset,
                      28,
                    ),
                    sliver: columns > 1
                        ? SliverGrid.builder(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisExtent: 98,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                            ),
                            itemCount: filteredSongs.length,
                            itemBuilder: (context, index) {
                              final song = filteredSongs[index];
                              final isSelected =
                                  _selectedDeleteIds.contains(song.id);
                              return _SongListItem(
                                song: song,
                                isOnlineSearch: false,
                                canManageSongs: canManageSongs,
                                isDeleteMode: _isDeleteMode && canManageSongs,
                                isSelectedForDelete: isSelected,
                                onTap: () {
                                  if (_isDeleteMode && canManageSongs) {
                                    _toggleSongSelection(song);
                                  } else {
                                    context.push(
                                      '/songs/${song.id}',
                                      extra: song,
                                    );
                                  }
                                },
                                onAddToLibrary: () =>
                                    _handleAddSongToLibrary(context, song),
                              );
                            },
                          )
                        : SliverList.builder(
                            itemCount: filteredSongs.length,
                            itemBuilder: (context, index) {
                              final song = filteredSongs[index];
                              final isSelected =
                                  _selectedDeleteIds.contains(song.id);
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _SongListItem(
                                  song: song,
                                  isOnlineSearch: false,
                                  canManageSongs: canManageSongs,
                                  isDeleteMode: _isDeleteMode && canManageSongs,
                                  isSelectedForDelete: isSelected,
                                  onTap: () {
                                    if (_isDeleteMode && canManageSongs) {
                                      _toggleSongSelection(song);
                                    } else {
                                      context.push(
                                        '/songs/${song.id}',
                                        extra: song,
                                      );
                                    }
                                  },
                                  onAddToLibrary: () =>
                                      _handleAddSongToLibrary(context, song),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            if (showAlphabetRail)
              Positioned(
                right: 4,
                top: 8,
                bottom: 12,
                child: AlphabetScrollIndexer(
                  selectedLetter: _selectedLocalLetter,
                  onLetterSelected: (letter) {
                    setState(() => _selectedLocalLetter = letter);
                    _scrollToLetter(
                      letter,
                      filteredSongs,
                      _localScrollController,
                      columns: columns,
                    );
                  },
                ),
              ),
          ],
        );
      },
      loading: () => CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: _LanguageToggleBar(
              selectedLanguage: selectedLanguage,
              onToggle: (lang) => _toggleLanguage(lang, false),
            ),
          ),
          const SliverFillRemaining(
            child: ShimmerListLoading(itemCount: 6),
          ),
        ],
      ),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Error loading songs: $err',
            style: GoogleFonts.plusJakartaSans(
              color: AppTheme.dangerColor(context),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1. Clean Header with MD/Admin-gated "+ New Song" and Checklist "Delete" Action
class _LibraryHeader extends StatelessWidget {
  final bool canManageSongs;
  final bool showDeleteButton;
  final bool isDeleteMode;
  final VoidCallback onToggleDeleteMode;
  final VoidCallback onCreateSong;

  const _LibraryHeader({
    required this.canManageSongs,
    required this.showDeleteButton,
    required this.isDeleteMode,
    required this.onToggleDeleteMode,
    required this.onCreateSong,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.backgroundColorDark.withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.94),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.dividerColor(context),
                width: 1,
              ),
            ),
          ),
          child: ResponsiveCenter(
            maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(
              horizontal: context.isTabletOrLarger ? 24 : 16,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.library_music_rounded,
                  color: AppTheme.accentColor(context),
                  size: 25,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Song Library',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryTextColor(context),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (showDeleteButton) ...[
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onToggleDeleteMode,
                    icon: Icon(
                      isDeleteMode
                          ? Icons.close_rounded
                          : Icons.delete_outline_rounded,
                      size: 17,
                    ),
                    label: Text(
                      isDeleteMode ? 'Cancel' : 'Delete',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDeleteMode
                          ? AppTheme.secondaryTextColor(context)
                          : AppTheme.dangerColor(context),
                      side: BorderSide(
                        color: isDeleteMode
                            ? AppTheme.dividerColor(context)
                            : AppTheme.dangerColor(context).withValues(alpha: 0.45),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      minimumSize: const Size(0, 38),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
                if (canManageSongs && !isDeleteMode) ...[
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: onCreateSong,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(
                      'New Song',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      minimumSize: const Size(0, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 2. Mode Switch ("My Library" vs "Online Search") — Primary Scope Selector
class _LibraryModeSegmentedControl extends StatelessWidget {
  final bool isOnline;
  final ValueChanged<bool> onModeChanged;
  final EdgeInsetsGeometry padding;

  const _LibraryModeSegmentedControl({
    required this.isOnline,
    required this.onModeChanged,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 6),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final trackColor = isDark
        ? Color.alphaBlend(
            AppTheme.primaryColor.withValues(alpha: 0.14),
            AppTheme.surfaceColor(context),
          )
        : Color.alphaBlend(
            AppTheme.primaryColor.withValues(alpha: 0.08),
            Colors.white,
          );
    final trackBorderColor = AppTheme.primaryColor.withValues(
      alpha: isDark ? 0.32 : 0.22,
    );

    return Padding(
      padding: padding,
      child: Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: trackColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: trackBorderColor, width: 1.2),
        ),
        child: Row(
          children: [
            Expanded(
              child: _ModeSegmentTab(
                label: 'Team Library',
                icon: Icons.groups_rounded,
                isActive: !isOnline,
                onTap: () => onModeChanged(false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _ModeSegmentTab(
                label: 'Online Catalog',
                icon: Icons.travel_explore_rounded,
                isActive: isOnline,
                onTap: () => onModeChanged(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeSegmentTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _ModeSegmentTab({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final inactiveColor = isDark
        ? const Color(0xFFCBD5E1)
        : const Color(0xFF1E3A8A);

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: isActive ? AppTheme.primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isActive
              ? [
                  BoxShadow(
                    color: AppTheme.primaryColor.withValues(
                      alpha: isDark ? 0.34 : 0.26,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            splashColor: AppTheme.primaryColor.withValues(alpha: 0.14),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 17,
                      color: isActive ? Colors.white : inactiveColor,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight:
                              isActive ? FontWeight.w800 : FontWeight.w700,
                          color: isActive ? Colors.white : inactiveColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. Contextual Search Bar with instant clear button
class _SearchBar extends StatefulWidget {
  final String initialQuery;
  final String hintText;
  final ValueChanged<String> onQueryChanged;
  final EdgeInsetsGeometry padding;

  const _SearchBar({
    required this.initialQuery,
    required this.hintText,
    required this.onQueryChanged,
    this.padding = const EdgeInsets.fromLTRB(16, 6, 16, 6),
  });

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(_SearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: widget.padding,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: TextField(
          controller: _controller,
          onChanged: (value) {
            setState(() {});
            widget.onQueryChanged(value);
          },
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.primaryTextColor(context),
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            hintText: widget.hintText,
            hintStyle: AppTheme.placeholderHintStyle(context),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppTheme.secondaryTextColor(context),
              size: 20,
            ),
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Clear search',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                    onPressed: () {
                      _controller.clear();
                      setState(() {});
                      widget.onQueryChanged('');
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        ),
      ),
    );
  }
}

/// 4. Senior-Friendly 3-Button Language Toggle (Tagalog | Bisaya | English)
/// Tapping an active language again un-highlights it and shows all songs.
class _LanguageToggleBar extends StatelessWidget {
  final String selectedLanguage;
  final ValueChanged<String> onToggle;

  const _LanguageToggleBar({
    required this.selectedLanguage,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    final options = [
      (
        value: SongLanguageHelper.tagalog,
        activeBg: const Color(0xFF7C3AED),
        dotColor: isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      ),
      (
        value: SongLanguageHelper.bisaya,
        activeBg: const Color(0xFF059669),
        dotColor: isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      ),
      (
        value: SongLanguageHelper.english,
        activeBg: isDark ? const Color(0xFF2563EB) : AppTheme.primaryColor,
        dotColor: isDark ? const Color(0xFF60A5FA) : AppTheme.primaryColor,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.translate_rounded,
                size: 14,
                color: AppTheme.secondaryTextColor(context),
              ),
              const SizedBox(width: 6),
              Text(
                'LANGUAGE',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (int i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _LanguageToggleButton(
                    label: options[i].value,
                    isSelected: selectedLanguage.toLowerCase() ==
                        options[i].value.toLowerCase(),
                    activeBg: options[i].activeBg,
                    dotColor: options[i].dotColor,
                    onTap: () => onToggle(options[i].value),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _LanguageToggleButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeBg;
  final Color dotColor;
  final VoidCallback onTap;

  const _LanguageToggleButton({
    required this.label,
    required this.isSelected,
    required this.activeBg,
    required this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: Material(
        color: isSelected ? activeBg : AppTheme.surfaceColor(context),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isSelected ? activeBg : AppTheme.borderColor(context),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isSelected)
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 17,
                      color: Colors.white,
                    )
                  else
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : AppTheme.primaryTextColor(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Checklist Action Bar shown when Delete mode is active in Song Library
class _DeleteChecklistBar extends StatelessWidget {
  final int selectedCount;
  final int totalCount;
  final VoidCallback onSelectAll;
  final VoidCallback onCancel;
  final VoidCallback onDeleteSelected;

  const _DeleteChecklistBar({
    required this.selectedCount,
    required this.totalCount,
    required this.onSelectAll,
    required this.onCancel,
    required this.onDeleteSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final danger = AppTheme.dangerColor(context);
    final allSelected = totalCount > 0 && selectedCount == totalCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: danger.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: danger.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: totalCount > 0 ? onSelectAll : null,
            icon: Icon(
              allSelected
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              size: 18,
            ),
            label: Text(
              allSelected ? 'Clear All' : 'Select All',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.primaryTextColor(context),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$selectedCount selected',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.secondaryTextColor(context),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onCancel,
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.secondaryTextColor(context),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Cancel'),
          ),
          const SizedBox(width: 6),
          ElevatedButton.icon(
            onPressed: selectedCount > 0 ? onDeleteSelected : null,
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: Text(
              selectedCount > 0 ? 'Delete ($selectedCount)' : 'Delete',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              disabledBackgroundColor:
                  const Color(0xFFEF4444).withValues(alpha: 0.35),
              disabledForegroundColor: Colors.white70,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              minimumSize: const Size(0, 34),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 5. Clean Elevated Song Card (Language + Inline Key on left; checklist mode or online save)
class _SongListItem extends ConsumerWidget {
  final Song song;
  final bool isOnlineSearch;
  final bool canManageSongs;
  final bool isDeleteMode;
  final bool isSelectedForDelete;
  final VoidCallback onTap;
  final VoidCallback onAddToLibrary;

  const _SongListItem({
    required this.song,
    required this.isOnlineSearch,
    required this.canManageSongs,
    this.isDeleteMode = false,
    this.isSelectedForDelete = false,
    required this.onTap,
    required this.onAddToLibrary,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    final isSavedAsync = ref.watch(isSongSavedProvider(song));
    final isSaved = song.isLocal || (isSavedAsync.value ?? false);

    final language = SongLanguageHelper.resolveLanguage(song);
    final Color langColor = switch (language) {
      SongLanguageHelper.bisaya =>
        isDark ? const Color(0xFF34D399) : const Color(0xFF059669),
      SongLanguageHelper.tagalog =>
        isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED),
      _ => accent,
    };

    return Container(
      decoration: AppTheme.cardDecoration(context, borderRadius: 14),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                if (isDeleteMode) ...[
                  Checkbox(
                    value: isSelectedForDelete,
                    onChanged: (_) => onTap(),
                    activeColor: const Color(0xFFEF4444),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 4),
                ],
                // Leading Cover Art
                SongCoverImage(
                  thumbnailUrl: song.thumbnailUrl,
                  title: song.title,
                  genre: song.genre,
                  youtubeUrl: song.youtubeUrl ??
                      SongYoutubeHelper.extractLinks(song).firstOrNull?.url,
                ),
                const SizedBox(width: 12),

                // Body: Song Title, Artist, and Clean Read-Only Metadata (Language + Key)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryTextColor(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        song.artist,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  langColor.withValues(alpha: isDark ? 0.16 : 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              language,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: langColor,
                              ),
                            ),
                          ),
                          if (song.originalKey.trim().isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.elevatedSurfaceColor(context),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Key ${song.originalKey.trim()}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.secondaryTextColor(context),
                                ),
                              ),
                            ),
                          if (!isOnlineSearch) ...[
                            Builder(
                              builder: (context) {
                                final isCustom = SongSourceHelper.isCustom(song);
                                final badgeColor = isCustom
                                    ? (isDark
                                        ? const Color(0xFFFBBF24)
                                        : const Color(0xFFD97706))
                                    : (isDark
                                        ? const Color(0xFF38BDF8)
                                        : const Color(0xFF0284C7));
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(
                                      alpha: isDark ? 0.16 : 0.12,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isCustom ? 'Custom' : 'Online',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: badgeColor,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),

                // Right side: Strictly ONE clear action
                if (isOnlineSearch) ...[
                  if (isSaved)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981)
                            .withValues(alpha: isDark ? 0.16 : 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 15,
                            color: AppTheme.successColor(context),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Saved',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.successColor(context),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (canManageSongs)
                    OutlinedButton.icon(
                      onPressed: onAddToLibrary,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Save'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: accent,
                        backgroundColor:
                            accent.withValues(alpha: isDark ? 0.12 : 0.06),
                        side: BorderSide(
                          color: accent.withValues(alpha: 0.4),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 38),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty State Widget
class _EmptySongListState extends StatelessWidget {
  final String query;
  final String selectedLanguage;
  final bool isOnlineSearch;
  final VoidCallback onSwitchToOnline;
  final VoidCallback onSearchAllLanguages;

  const _EmptySongListState({
    required this.query,
    required this.selectedLanguage,
    required this.isOnlineSearch,
    required this.onSwitchToOnline,
    required this.onSearchAllLanguages,
  });

  @override
  Widget build(BuildContext context) {
    final hasLanguageFilter = selectedLanguage != 'All';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isOnlineSearch
                  ? Icons.search_off_rounded
                  : Icons.library_music_outlined,
              size: 54,
              color: AppTheme.secondaryTextColor(context).withValues(alpha: 0.55),
            ),
            const SizedBox(height: 14),
            Text(
              isOnlineSearch
                  ? (hasLanguageFilter
                      ? 'No $selectedLanguage Songs Found Online'
                      : 'No Songs Found Online')
                  : (hasLanguageFilter
                      ? 'No $selectedLanguage Songs in Library'
                      : 'No Songs in Library'),
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryTextColor(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              !isOnlineSearch
                  ? (query.isNotEmpty
                      ? 'No team songs match "$query". Try Online Catalog or show all languages.'
                      : hasLanguageFilter
                          ? 'No $selectedLanguage songs in Team Library yet. Switch to Online Catalog or tap + to add one!'
                          : 'Your Team Library is empty. Switch to Online Catalog or tap + to add a custom song.')
                  : (query.isNotEmpty
                      ? 'No ${hasLanguageFilter ? '$selectedLanguage ' : ''}online catalog songs match "$query".'
                      : 'Tap the highlighted language again to view all songs.'),
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.secondaryTextColor(context),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                if (hasLanguageFilter)
                  ElevatedButton.icon(
                    onPressed: onSearchAllLanguages,
                    icon: const Icon(Icons.translate_rounded, size: 18),
                    label: Text(
                      query.isNotEmpty
                          ? 'Search All Languages'
                          : 'Show All Languages',
                    ),
                  ),
                if (!isOnlineSearch)
                  OutlinedButton.icon(
                    onPressed: onSwitchToOnline,
                    icon: const Icon(Icons.travel_explore_rounded, size: 18),
                    label: const Text('Browse Online Catalog'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceFilterBar extends StatelessWidget {
  final String selectedSource;
  final ValueChanged<String> onSelect;

  const _SourceFilterBar({
    required this.selectedSource,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);
    const options = [
      SongSourceHelper.filterAll,
      SongSourceHelper.filterCustom,
      SongSourceHelper.filterOnline,
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            ChoiceChip(
              label: Text(options[i]),
              selected: selectedSource == options[i],
              onSelected: (_) => onSelect(options[i]),
              selectedColor: accent.withValues(alpha: isDark ? 0.24 : 0.14),
              labelStyle: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: selectedSource == options[i]
                    ? FontWeight.w700
                    : FontWeight.w600,
                color: selectedSource == options[i]
                    ? accent
                    : AppTheme.secondaryTextColor(context),
              ),
              side: BorderSide(
                color: selectedSource == options[i]
                    ? accent.withValues(alpha: 0.45)
                    : AppTheme.borderColor(context),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ],
      ),
    );
  }
}
