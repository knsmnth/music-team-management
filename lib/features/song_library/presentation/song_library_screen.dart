import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../data/dummy_song_data.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/services/song_language_helper.dart';
import 'widgets/alphabet_scroll_indexer.dart';
import 'widgets/song_cover_image.dart';

class SongLibraryScreen extends ConsumerStatefulWidget {
  const SongLibraryScreen({super.key});

  @override
  ConsumerState<SongLibraryScreen> createState() => _SongLibraryScreenState();
}

class _SongLibraryScreenState extends ConsumerState<SongLibraryScreen> {
  late final ScrollController _onlineScrollController;
  late final ScrollController _localScrollController;
  String? _selectedLocalLetter;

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
      // Trigger next page when within 250 pixels of list end
      if (maxScroll - currentScroll <= 250) {
        ref.read(onlineSongsPaginationProvider.notifier).fetchNextPage();
      }
    }
  }

  void _scrollToLetter(String letter, List<Song> songs, ScrollController controller) {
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
      } else {
        if (title.startsWith(targetChar)) {
          targetIndex = i;
          break;
        }
      }
    }

    // If exact letter match not found, find the first song alphabetically greater than the target letter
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
      // Approximate height per item is ~76px
      final targetOffset = (targetIndex * 76.0).clamp(0.0, controller.position.maxScrollExtent);
      controller.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _confirmDeleteSong(BuildContext context, Song song) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 24),
            const SizedBox(width: 8),
            Text(
              'Remove from Library',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                fontSize: 17,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to remove "${song.title}" from your saved song library?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(
              'Remove',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final repo = ref.read(songRepositoryProvider);
      await repo.removeSongFromLibraryBySong(song);
      ref.read(libraryRefreshTriggerProvider.notifier).state++;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.delete_sweep_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Removed "${song.title}" from Song Library.',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF334155),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(searchQueryProvider);
    final selectedCategory = ref.watch(selectedFilterProvider);
    final selectedLanguage = ref.watch(selectedLanguageProvider);
    final isOnlineSearch = ref.watch(isOnlineSearchProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1. Header (Cleaned up: redundant cloud icon removed)
                const _LibraryHeader(),

                // 2. Search Bar with Clear Button
                _SearchBar(
                  initialQuery: searchQuery,
                  onQueryChanged: (query) {
                    ref.read(searchQueryProvider.notifier).state = query;
                    if (isOnlineSearch) {
                      ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(query);
                    }
                  },
                ),

                // 3. Segmented Control Toggle ("My Song Library" vs "Online Search")
                _LibraryModeSegmentedControl(
                  isOnline: isOnlineSearch,
                  onModeChanged: (isOnline) {
                    ref.read(isOnlineSearchProvider.notifier).state = isOnline;
                    if (isOnline) {
                      ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(searchQuery);
                    }
                  },
                ),

                // 4. Language & Genre Filter Chips (Displayed in Local Mode)
                if (!isOnlineSearch) ...[
                  _HorizontalFilterBar(
                    options: SongLanguageHelper.filterOptions,
                    selectedOption: selectedLanguage,
                    onSelected: (lang) {
                      ref.read(selectedLanguageProvider.notifier).state = lang;
                    },
                    usePrimaryAccent: true,
                    height: 38,
                  ),
                  _HorizontalFilterBar(
                    options: DummySongData.filterCategories,
                    selectedOption: selectedCategory,
                    onSelected: (category) {
                      ref.read(selectedFilterProvider.notifier).state = category;
                    },
                  ),
                ],

                // 5. Song List View (Infinite Scrolling & Alphabet Indexing in Online Mode)
                Expanded(
                  child: isOnlineSearch
                      ? _buildOnlineSearchListView(context)
                      : _buildLocalLibraryListView(context, searchQuery, selectedCategory),
                ),
              ],
            ),

            // Floating Action Button to create custom songs
            Positioned(
              right: 20,
              bottom: 20,
              child: _AddSongFab(
                onPressed: () => context.push('/songs/new'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the high-performance Online Search list view with infinite scroll & A-Z indexer
  Widget _buildOnlineSearchListView(BuildContext context) {
    final paginationState = ref.watch(onlineSongsPaginationProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (paginationState.isLoadingFirstPage) {
      return const ShimmerListLoading(itemCount: 8);
    }

    if (paginationState.errorMessage != null && paginationState.songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text(
                'Could not load online songs',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                paginationState.errorMessage!,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => ref.read(onlineSongsPaginationProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (paginationState.songs.isEmpty) {
      return _EmptySongListState(
        query: paginationState.searchQuery,
        category: '',
        isOnlineSearch: true,
        onSwitchToOnline: () {},
      );
    }

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: () => ref.read(onlineSongsPaginationProvider.notifier).refresh(),
          child: ListView.separated(
            controller: _onlineScrollController,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.only(
              top: 8,
              left: 16,
              right: 38, // Provide breathing room for right-hand Alphabet Indexer
              bottom: 80,
            ),
            itemCount: paginationState.songs.length + (paginationState.isLoadingMore ? 1 : 0),
            separatorBuilder: (context, index) => Container(
              height: 1,
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            ),
            itemBuilder: (context, index) {
              if (index == paginationState.songs.length) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Center(
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppTheme.primaryColor.withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                );
              }

              final song = paginationState.songs[index];
              return _SongListItem(
                song: song,
                isOnlineSearch: true,
                onTap: () {
                  context.push('/songs/${song.id}', extra: song);
                },
                onAddToLibrary: () async {
                  final repo = ref.read(songRepositoryProvider);
                  await repo.addSongToLibrary(song);
                  ref.read(libraryRefreshTriggerProvider.notifier).state++;
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Added "${song.title}" to Song Library! 🎉'),
                        backgroundColor: const Color(0xFF10B981),
                        behavior: SnackBarBehavior.floating,
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                onDeleteFromLibrary: () => _confirmDeleteSong(context, song),
              );
            },
          ),
        ),

        // Interactive A-Z Alphabet Scroll Indexer Bar on the right edge
        Positioned(
          right: 4,
          top: 8,
          bottom: 80,
          child: AlphabetScrollIndexer(
            selectedLetter: paginationState.selectedLetter,
            onLetterSelected: (letter) {
              ref.read(onlineSongsPaginationProvider.notifier).selectLetter(letter);
              _scrollToLetter(letter, paginationState.songs, _onlineScrollController);
            },
          ),
        ),
      ],
    );
  }

  /// Builds local song library list view
  Widget _buildLocalLibraryListView(BuildContext context, String searchQuery, String selectedCategory) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);

    return filteredSongsAsync.when(
      data: (filteredSongs) {
        if (filteredSongs.isEmpty) {
          return _EmptySongListState(
            query: searchQuery,
            category: selectedCategory,
            isOnlineSearch: false,
            onSwitchToOnline: () {
              ref.read(isOnlineSearchProvider.notifier).state = true;
              ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(searchQuery);
            },
          );
        }

        return Stack(
          children: [
            RefreshIndicator(
              onRefresh: () async {
                ref.read(libraryRefreshTriggerProvider.notifier).state++;
                await ref.read(allSongsProvider.future);
              },
              child: ListView.separated(
                controller: _localScrollController,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: const EdgeInsets.only(
                  top: 8,
                  left: 16,
                  right: 38,
                  bottom: 80,
                ),
                itemCount: filteredSongs.length,
                separatorBuilder: (context, index) => Container(
                  height: 1,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF8FAFC),
                ),
                itemBuilder: (context, index) {
                  final song = filteredSongs[index];
                  return _SongListItem(
                    song: song,
                    isOnlineSearch: false,
                    onTap: () {
                      context.push('/songs/${song.id}', extra: song);
                    },
                    onAddToLibrary: () async {
                      final repo = ref.read(songRepositoryProvider);
                      await repo.addSongToLibrary(song);
                      ref.read(libraryRefreshTriggerProvider.notifier).state++;
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Added "${song.title}" to Song Library! 🎉'),
                            backgroundColor: const Color(0xFF10B981),
                            behavior: SnackBarBehavior.floating,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    onDeleteFromLibrary: () => _confirmDeleteSong(context, song),
                  );
                },
              ),
            ),
            Positioned(
              right: 4,
              top: 8,
              bottom: 80,
              child: AlphabetScrollIndexer(
                selectedLetter: _selectedLocalLetter,
                onLetterSelected: (letter) {
                  setState(() => _selectedLocalLetter = letter);
                  _scrollToLetter(letter, filteredSongs, _localScrollController);
                },
              ),
            ),
          ],
        );
      },
      loading: () => const ShimmerListLoading(itemCount: 6),
      error: (err, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Error loading songs: $err',
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFFEF4444),
            ),
          ),
        ),
      ),
    );
  }
}

/// 1. Header Widget (Cloud icon removed for clean navigation)
class _LibraryHeader extends StatelessWidget {
  const _LibraryHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.9)
                : Colors.white.withValues(alpha: 0.9),
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFF1F5F9),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.library_music_rounded,
                color: AppTheme.primaryColor,
                size: 26,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Song Library',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: () => context.push('/songs/new'),
                tooltip: 'Create Custom Song',
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: AppTheme.primaryColor,
                  size: 24,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Search Bar Widget with instant clear button
class _SearchBar extends StatefulWidget {
  final String initialQuery;
  final ValueChanged<String> onQueryChanged;

  const _SearchBar({
    required this.initialQuery,
    required this.onQueryChanged,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: TextField(
          controller: _controller,
          onChanged: widget.onQueryChanged,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Search songs by title, artist, or chords...',
            hintStyle: AppTheme.placeholderHintStyle(context),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
            suffixIcon: _controller.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF94A3B8)),
                    onPressed: () {
                      _controller.clear();
                      widget.onQueryChanged('');
                    },
                  )
                : null,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

/// 3. Segmented Control Toggle Widget ("My Song Library" vs "Online Search")
class _LibraryModeSegmentedControl extends StatelessWidget {
  final bool isOnline;
  final ValueChanged<bool> onModeChanged;

  const _LibraryModeSegmentedControl({
    required this.isOnline,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Container(
        height: 40,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => onModeChanged(false),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: !isOnline
                        ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: !isOnline ? AppTheme.cardShadow : null,
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bookmark_rounded,
                          size: 16,
                          color: !isOnline
                              ? AppTheme.primaryColor
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'My Song Library',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: !isOnline
                                ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => onModeChanged(true),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: isOnline
                        ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: isOnline ? AppTheme.cardShadow : null,
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.travel_explore_rounded,
                          size: 16,
                          color: isOnline
                              ? AppTheme.primaryColor
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Online Search',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isOnline
                                ? (isDark ? AppTheme.textLight : AppTheme.textDark)
                                : const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4. Reusable Horizontal Filter Pill Bar (Language & Genre)
class _HorizontalFilterBar extends StatelessWidget {
  final List<String> options;
  final String selectedOption;
  final ValueChanged<String> onSelected;
  final bool usePrimaryAccent;
  final double height;

  const _HorizontalFilterBar({
    required this.options,
    required this.selectedOption,
    required this.onSelected,
    this.usePrimaryAccent = false,
    this.height = 42,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: height,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: options.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = options[index];
          final isSelected = option == selectedOption;
          final activeBg = usePrimaryAccent
              ? AppTheme.primaryColor
              : (isDark ? Colors.white : const Color(0xFF0F172A));
          final activeFg = usePrimaryAccent
              ? Colors.white
              : (isDark ? const Color(0xFF0F172A) : Colors.white);

          return InkWell(
            onTap: () => onSelected(option),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? activeBg
                    : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  option,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? activeFg
                        : (isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 5. Song List Item Widget with Title, Artist, Genre, Key, In-Library Status, and Delete Action
class _SongListItem extends ConsumerWidget {
  final Song song;
  final bool isOnlineSearch;
  final VoidCallback onTap;
  final VoidCallback onAddToLibrary;
  final VoidCallback onDeleteFromLibrary;

  const _SongListItem({
    required this.song,
    required this.isOnlineSearch,
    required this.onTap,
    required this.onAddToLibrary,
    required this.onDeleteFromLibrary,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isSavedAsync = ref.watch(isSongSavedProvider(song));
    final isSaved = song.isLocal || (isSavedAsync.value ?? false);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              // Leading Song Cover Photo
              SongCoverImage(
                thumbnailUrl: song.thumbnailUrl,
                title: song.title,
                genre: song.genre,
                youtubeUrl: song.youtubeUrl,
              ),
              const SizedBox(width: 12),
              // Body: Song Title, Artist & Genre
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      song.artist,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.normal,
                        color: const Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Builder(
                          builder: (context) {
                            final language = SongLanguageHelper.resolveLanguage(song);
                            final Color badgeColor = switch (language) {
                              SongLanguageHelper.bisaya => const Color(0xFF0D9488),
                              SongLanguageHelper.tagalog => const Color(0xFF7C3AED),
                              _ => AppTheme.primaryColor,
                            };
                            return Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                language,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: badgeColor,
                                ),
                              ),
                            );
                          },
                        ),
                        if (song.genre != null && song.genre!.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF334155).withValues(alpha: 0.6)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              song.genre!,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        if (song.bpm != null) ...[
                          Text(
                            '${song.bpm} BPM',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Right side: Key Badge, In-Library Indicator, and Delete / Add Actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF135BEC).withValues(alpha: 0.15)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'KEY: ${song.originalKey.toUpperCase()}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (isSaved)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: Color(0xFF10B981),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'In Library',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF10B981),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: onDeleteFromLibrary,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.all(4.0),
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                              color: isDark ? const Color(0xFFEF4444).withValues(alpha: 0.8) : const Color(0xFFEF4444),
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    InkWell(
                      onTap: onAddToLibrary,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppTheme.primaryColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.add_rounded,
                              size: 14,
                              color: AppTheme.primaryColor,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              'Add',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 6. Floating Action Button Widget
class _AddSongFab extends StatelessWidget {
  final VoidCallback onPressed;

  const _AddSongFab({
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: const BoxDecoration(
        color: AppTheme.primaryColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(59, 130, 246, 0.35),
            offset: Offset(0, 10),
            blurRadius: 15,
            spreadRadius: -3,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: const Center(
            child: Icon(
              Icons.add_rounded,
              color: Colors.white,
              size: 28,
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
  final String category;
  final bool isOnlineSearch;
  final VoidCallback onSwitchToOnline;

  const _EmptySongListState({
    required this.query,
    required this.category,
    required this.isOnlineSearch,
    required this.onSwitchToOnline,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isOnlineSearch ? Icons.cloud_off_rounded : Icons.search_off_rounded,
              size: 60,
              color: AppTheme.textSlate.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              isOnlineSearch ? 'No Songs Found Online' : 'No Songs in Local Library',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.textLight
                    : AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              !isOnlineSearch
                  ? (query.isNotEmpty
                      ? 'No songs in your library match "$query". Try searching the online music catalog!'
                      : 'Your local song library is empty. Discover songs online to add them.')
                  : (query.isNotEmpty
                      ? 'No online songs match "$query". Try searching with another song title or artist.'
                      : 'No songs found starting with this letter. Try selecting another letter or clearing filter.'),
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: AppTheme.textSlate,
              ),
            ),
            if (!isOnlineSearch) ...[
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => context.push('/songs/new'),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Create Custom Song'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onSwitchToOnline,
                    icon: const Icon(Icons.travel_explore_rounded, size: 18),
                    label: const Text('Search Online'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
