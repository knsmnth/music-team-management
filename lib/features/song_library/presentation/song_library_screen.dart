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

class SongLibraryScreen extends ConsumerWidget {
  const SongLibraryScreen({super.key});

  Future<void> _confirmDeleteSong(BuildContext context, WidgetRef ref, Song song) async {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);
    final searchQuery = ref.watch(searchQueryProvider);
    final selectedCategory = ref.watch(selectedFilterProvider);
    final isOnlineSearch = ref.watch(isOnlineSearchProvider);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // 1. Header (Glassmorphic ~64px height)
                _LibraryHeader(
                  isOnlineSearch: isOnlineSearch,
                  onToggleOnlineSearch: () {
                    final current = ref.read(isOnlineSearchProvider);
                    ref.read(isOnlineSearchProvider.notifier).state = !current;
                  },
                ),
                // 2. Search Bar with Clear Button
                _SearchBar(
                  initialQuery: searchQuery,
                  onQueryChanged: (query) {
                    ref.read(searchQueryProvider.notifier).state = query;
                  },
                ),
                // 3. Segmented Control Toggle ("My Song Library" vs "Online Discovery")
                _LibraryModeSegmentedControl(
                  isOnline: isOnlineSearch,
                  onModeChanged: (isOnline) {
                    ref.read(isOnlineSearchProvider.notifier).state = isOnline;
                  },
                ),
                // 4. Filter Chips (Horizontal Scroll)
                _FilterChips(
                  selectedCategory: selectedCategory,
                  onCategorySelected: (category) {
                    ref.read(selectedFilterProvider.notifier).state = category;
                  },
                ),
                // 5. Song List (Vertical Scroll with Shimmer & AsyncValue .when)
                Expanded(
                  child: filteredSongsAsync.when(
                    data: (filteredSongs) {
                      if (filteredSongs.isEmpty) {
                        return _EmptySongListState(
                          query: searchQuery,
                          category: selectedCategory,
                          isOnlineSearch: isOnlineSearch,
                          onSwitchToOnline: () {
                            ref.read(isOnlineSearchProvider.notifier).state = true;
                          },
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: () async {
                          ref.read(libraryRefreshTriggerProvider.notifier).state++;
                        },
                        child: ListView.separated(
                          padding: const EdgeInsets.only(
                            top: 8,
                            left: 16,
                            right: 16,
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
                              isOnlineSearch: isOnlineSearch,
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
                              onDeleteFromLibrary: () => _confirmDeleteSong(context, ref, song),
                            );
                          },
                        ),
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
                  ),
                ),
              ],
            ),
            // Floating Action Button to toggle / discover songs
            Positioned(
              right: 20,
              bottom: 20,
              child: _AddSongFab(
                isOnlineSearch: isOnlineSearch,
                onPressed: () {
                  final current = ref.read(isOnlineSearchProvider);
                  ref.read(isOnlineSearchProvider.notifier).state = !current;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(!current
                          ? 'Online Music Catalog Enabled 🌐'
                          : 'Local Song Library Active 📱'),
                      duration: const Duration(seconds: 1),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1. Header Widget
class _LibraryHeader extends StatelessWidget {
  final bool isOnlineSearch;
  final VoidCallback onToggleOnlineSearch;

  const _LibraryHeader({
    required this.isOnlineSearch,
    required this.onToggleOnlineSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 64,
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
                child: Row(
                  children: [
                    Text(
                      'Song Library',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (isOnlineSearch) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF135BEC).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'ONLINE SEARCH',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ],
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
              IconButton(
                onPressed: onToggleOnlineSearch,
                tooltip: isOnlineSearch ? 'Switch to My Library' : 'Discover Online Songs',
                icon: Icon(
                  isOnlineSearch ? Icons.cloud_done_rounded : Icons.cloud_outlined,
                  color: isOnlineSearch ? AppTheme.primaryColor : (isDark ? AppTheme.textLight : AppTheme.textDark),
                  size: 22,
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
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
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
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: const Color(0xFF94A3B8),
            ),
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

/// 3. Segmented Control Toggle Widget ("My Library" vs "Online Catalog")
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
                          'Online Search & Chords',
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

/// 4. Filter Chips Horizontal Scroll Widget
class _FilterChips extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;

  const _FilterChips({
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    const categories = DummySongData.filterCategories;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = category == selectedCategory;

          return InkWell(
            onTap: () => onCategorySelected(category),
            borderRadius: BorderRadius.circular(20),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? Colors.white : const Color(0xFF0F172A))
                    : (isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  category,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected
                        ? (isDark ? const Color(0xFF0F172A) : Colors.white)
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
              // Leading Thumbnail or Genre Icon
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: const Color(0xFF1E293B),
                  image: song.thumbnailUrl != null
                      ? DecorationImage(
                          image: NetworkImage(song.thumbnailUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        color: Colors.black.withValues(alpha: 0.25),
                      ),
                      const Icon(
                        Icons.music_note_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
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
                        // Delete Button when song is saved in library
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
  final bool isOnlineSearch;
  final VoidCallback onPressed;

  const _AddSongFab({
    required this.isOnlineSearch,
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
          child: Center(
            child: Icon(
              isOnlineSearch ? Icons.bookmark_added_rounded : Icons.search_rounded,
              color: Colors.white,
              size: 26,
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
                  : 'No online songs match "$query". Try searching with another song title or artist.',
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
