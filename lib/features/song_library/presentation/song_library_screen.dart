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
                // 1. Header (Glassmorphic ~104px height including SafeArea)
                _LibraryHeader(
                  isOnlineSearch: isOnlineSearch,
                  onToggleOnlineSearch: () {
                    final current = ref.read(isOnlineSearchProvider);
                    ref.read(isOnlineSearchProvider.notifier).state = !current;
                  },
                ),
                // 2. Search Bar
                _SearchBar(
                  initialQuery: searchQuery,
                  onQueryChanged: (query) {
                    ref.read(searchQueryProvider.notifier).state = query;
                  },
                ),
                // 3. Segmented Control Toggle ("Local Isar" vs "Online API")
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
                      return ListView.separated(
                        padding: const EdgeInsets.only(
                          top: 8,
                          left: 16,
                          right: 16,
                          bottom: 80, // Space for FAB & Bottom Nav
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
                            onTap: () {
                              context.go('/songs/${song.id}');
                            },
                            onDownload: song.isLocal
                                ? null
                                : () async {
                                    await ref
                                        .read(songRepositoryProvider)
                                        .downloadSongToLibrary(song);
                                    ref.invalidate(filteredSongsProvider);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Downloaded "${song.title}" to offline library!'),
                                        ),
                                      );
                                    }
                                  },
                          );
                        },
                      );
                    },
                    loading: () => const ShimmerListLoading(itemCount: 6),
                    error: (err, stack) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Network / Database Error: $err',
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
            // 6. Floating Action Button (FAB)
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
                          ? 'Online Search Mode Enabled 🌐'
                          : 'Offline Library Mode Enabled 📱'),
                      duration: const Duration(seconds: 1),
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
              IconButton(
                onPressed: () {},
                icon: Icon(
                  Icons.menu_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 24,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      'Available Song List',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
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
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF135BEC).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'API',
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
                onPressed: onToggleOnlineSearch,
                tooltip: isOnlineSearch ? 'Switch to Offline' : 'Search Online API',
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

/// 2. Search Bar Widget
class _SearchBar extends StatelessWidget {
  final String initialQuery;
  final ValueChanged<String> onQueryChanged;

  const _SearchBar({
    required this.initialQuery,
    required this.onQueryChanged,
  });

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
          onChanged: onQueryChanged,
          controller: TextEditingController(text: initialQuery)
            ..selection = TextSelection.fromPosition(
              TextPosition(offset: initialQuery.length),
            ),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: isDark ? AppTheme.textLight : AppTheme.textDark,
          ),
          decoration: InputDecoration(
            border: InputBorder.none,
            hintText: 'Search by title, artist, or theme...',
            hintStyle: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: const Color(0xFF94A3B8),
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: Color(0xFF94A3B8),
              size: 20,
            ),
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      ),
    );
  }
}

/// 3. Segmented Control Toggle Widget ("Local Isar" vs "Online API")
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
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
      child: Container(
        height: 38,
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
                          Icons.phone_android_rounded,
                          size: 15,
                          color: !isOnline
                              ? AppTheme.primaryColor
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Local Offline',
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
                          Icons.cloud_rounded,
                          size: 15,
                          color: isOnline
                              ? AppTheme.primaryColor
                              : const Color(0xFF64748B),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Online API',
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
      height: 52,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

/// 5. Song List Item Widget with Cloud vs Device Badge Indicator
class _SongListItem extends StatelessWidget {
  final Song song;
  final VoidCallback onTap;
  final VoidCallback? onDownload;

  const _SongListItem({
    required this.song,
    required this.onTap,
    this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              // Leading Thumbnail with status overlay
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: const Color(0xFF1E293B),
                  image: song.thumbnailUrl != null
                      ? DecorationImage(
                          image: NetworkImage(song.thumbnailUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        color: Colors.black.withValues(alpha: 0.25),
                      ),
                      const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Body: Song Title & Artist
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            song.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Cloud vs Device Storage Badge Indicator
                        const SizedBox(width: 6),
                        if (song.isLocal)
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: Color(0xFF22C55E), // Green for offline Isar item
                          )
                        else
                          IconButton(
                            onPressed: onDownload,
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.cloud_download_outlined,
                              size: 20,
                              color: AppTheme.primaryColor, // Blue for online API item
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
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
                    Wrap(
                      spacing: 4,
                      children: song.themes.map((theme) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF334155).withValues(alpha: 0.5)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            theme,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSlate,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF135BEC).withValues(alpha: 0.15)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      song.defaultKey.toUpperCase(),
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (song.hasChords)
                        const Icon(
                          Icons.music_note_rounded,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                      if (song.youtubeUrl != null) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.play_circle_outline_rounded,
                          size: 16,
                          color: Color(0xFFEF4444),
                        ),
                      ],
                    ],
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
      width: 56,
      height: 56,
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
              isOnlineSearch ? Icons.cloud_rounded : Icons.add_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}

/// Empty State Widget with Typography Polish & Action Button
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
              size: 64,
              color: AppTheme.textSlate.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              isOnlineSearch
                  ? 'No Songs Found Online'
                  : 'No Songs Found Locally',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppTheme.textLight
                    : AppTheme.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              !isOnlineSearch
                  ? 'No local offline songs match "$query" in "$category". Try searching online!'
                  : 'No online songs match "$query". Check your query or network.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: AppTheme.textSlate,
              ),
            ),
            if (!isOnlineSearch) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: onSwitchToOnline,
                icon: const Icon(Icons.cloud_rounded),
                label: const Text('Search Online API'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
