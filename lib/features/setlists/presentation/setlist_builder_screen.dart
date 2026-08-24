import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../../song_library/domain/entities/song.dart';
import '../../song_library/domain/providers/song_library_providers.dart';
import '../domain/providers/setlist_provider.dart';

class SetlistBuilderScreen extends ConsumerWidget {
  final String eventId;

  const SetlistBuilderScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setlist = ref.watch(setlistProvider(eventId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Setlist Builder',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/calendar/$eventId');
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.cardColorDark : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                ),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.playlist_add_check_rounded,
                      color: AppTheme.primaryColor,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sunday Service Setlist',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${setlist.fastSongs.length} Fast • ${setlist.slowSongs.length} Slow Songs',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppTheme.textSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 1. Fast Songs Drop Zone
            _SetlistSection(
              title: '⚡ Fast Songs (Praise)',
              badgeColor: const Color(0xFFEAB308), // Yellow/Gold
              songs: setlist.fastSongs,
              onAddSong: () {
                _openSongPickerModal(context, ref, isFastSection: true);
              },
              onRemoveSong: (index) {
                ref.read(setlistProvider(eventId).notifier).removeFastSong(index);
              },
              onReorder: (oldIndex, newIndex) {
                ref.read(setlistProvider(eventId).notifier).reorderFastSongs(oldIndex, newIndex);
              },
            ),
            const SizedBox(height: 24),

            // 2. Slow Songs Drop Zone
            _SetlistSection(
              title: '🕊️ Slow Songs (Worship)',
              badgeColor: const Color(0xFF8B5CF6), // Purple
              songs: setlist.slowSongs,
              onAddSong: () {
                _openSongPickerModal(context, ref, isFastSection: false);
              },
              onRemoveSong: (index) {
                ref.read(setlistProvider(eventId).notifier).removeSlowSong(index);
              },
              onReorder: (oldIndex, newIndex) {
                ref.read(setlistProvider(eventId).notifier).reorderSlowSongs(oldIndex, newIndex);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openSongPickerModal(BuildContext context, WidgetRef ref, {required bool isFastSection}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SongPickerModal(
          isFastSection: isFastSection,
          onSongSelected: (song, youtubeUrl) {
            if (isFastSection) {
              ref.read(setlistProvider(eventId).notifier).addFastSong(song, youtubeUrl: youtubeUrl);
            } else {
              ref.read(setlistProvider(eventId).notifier).addSlowSong(song, youtubeUrl: youtubeUrl);
            }
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added "${song.title}" to ${isFastSection ? "Fast" : "Slow"} songs!'),
              ),
            );
          },
        );
      },
    );
  }
}

class _SetlistSection extends StatelessWidget {
  final String title;
  final Color badgeColor;
  final List<Song> songs;
  final VoidCallback onAddSong;
  final ValueChanged<int> onRemoveSong;
  final ReorderCallback onReorder;

  const _SetlistSection({
    required this.title,
    required this.badgeColor,
    required this.songs,
    required this.onAddSong,
    required this.onRemoveSong,
    required this.onReorder,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? AppTheme.textLight : AppTheme.textDark,
              ),
            ),
            TextButton.icon(
              onPressed: onAddSong,
              icon: Icon(Icons.add_circle_outline_rounded, size: 18, color: badgeColor),
              label: Text(
                'Add Song',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: badgeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (songs.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? AppTheme.cardColorDark.withValues(alpha: 0.5) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                style: BorderStyle.solid,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.queue_music_rounded,
                  size: 36,
                  color: AppTheme.textSlate.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'No songs added yet',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    color: AppTheme.textSlate,
                  ),
                ),
              ],
            ),
          )
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: songs.length,
            // ignore: deprecated_member_use
            onReorder: onReorder,
            itemBuilder: (context, index) {
              final song = songs[index];
              return Container(
                key: ValueKey('${song.id}_$index'),
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.cardColorDark : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                  ),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.drag_indicator_rounded, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: badgeColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '#${index + 1}',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                          Text(
                            '${song.artist} • Key of ${song.defaultKey}',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppTheme.textSlate,
                            ),
                          ),
                          if (song.youtubeUrl != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '▶ ${song.youtubeUrl}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                color: const Color(0xFFEF4444),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                      onPressed: () => onRemoveSong(index),
                    ),
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

class _SongPickerModal extends ConsumerStatefulWidget {
  final bool isFastSection;
  final void Function(Song song, String? youtubeUrl) onSongSelected;

  const _SongPickerModal({
    required this.isFastSection,
    required this.onSongSelected,
  });

  @override
  ConsumerState<_SongPickerModal> createState() => _SongPickerModalState();
}

class _SongPickerModalState extends ConsumerState<_SongPickerModal> {
  final TextEditingController _youtubeController = TextEditingController();
  Song? _selectedSong;

  @override
  void dispose() {
    _youtubeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DraggableScrollableSheet(
      initialChildSize: 0.8,
      maxChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF94A3B8),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Song for ${widget.isFastSection ? "Fast" : "Slow"} Setlist',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              // YouTube URL optional field
              TextField(
                controller: _youtubeController,
                style: GoogleFonts.plusJakartaSans(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Attach YouTube URL (Optional)',
                  hintText: 'https://youtube.com/watch?v=...',
                  prefixIcon: const Icon(Icons.link_rounded, size: 18),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: filteredSongsAsync.when(
                  data: (songs) {
                    return ListView.separated(
                      controller: scrollController,
                      itemCount: songs.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final song = songs[index];
                        final isSelected = _selectedSong?.id == song.id;

                        return ListTile(
                          onTap: () {
                            setState(() {
                              _selectedSong = song;
                            });
                          },
                          selected: isSelected,
                          selectedTileColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                          title: Text(
                            song.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${song.artist} • ${song.defaultKey}',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12),
                          ),
                          trailing: isSelected
                              ? IconButton(
                                  icon: const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor),
                                  onPressed: () {
                                    widget.onSongSelected(song, _youtubeController.text);
                                  },
                                )
                              : const Icon(Icons.add_rounded),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Center(child: Text('Error: $err')),
                ),
              ),
              if (_selectedSong != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.onSongSelected(_selectedSong!, _youtubeController.text);
                    },
                    child: Text('Add "${_selectedSong!.title}"'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
