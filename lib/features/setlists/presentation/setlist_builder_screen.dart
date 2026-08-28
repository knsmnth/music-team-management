import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../song_library/domain/entities/song.dart';
import '../../song_library/domain/providers/song_library_providers.dart';
import '../domain/entities/setlist.dart';
import '../domain/providers/setlist_provider.dart';

class SetlistBuilderScreen extends ConsumerStatefulWidget {
  final String eventId;

  const SetlistBuilderScreen({super.key, required this.eventId});

  @override
  ConsumerState<SetlistBuilderScreen> createState() => _SetlistBuilderScreenState();
}

class _SetlistBuilderScreenState extends ConsumerState<SetlistBuilderScreen> {
  late final TextEditingController _titleController;
  String? _selectedEventId;
  String _selectedEventTitle = '';
  DateTime? _selectedEventDate;
  bool _isSaving = false;
  bool _isTitleUserEdited = false;

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.eventId.isNotEmpty && widget.eventId != 'new' ? widget.eventId : null;
    _titleController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _openAddCategoryDialog(BuildContext context, String currentKey) {
    final nameController = TextEditingController();
    String selectedIcon = '🎵';
    final icons = ['🎵', '⚡', '🕊️', '📖', '✨', '🎸', '🎹', '🥁', '🙌'];

    showDialog(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Text(
                'Add Song Category',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Category Name',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'e.g. Offering Song, Opening Hymn',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select Emoji / Icon',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: icons.map((icon) {
                      final isSelected = selectedIcon == icon;
                      return InkWell(
                        onTap: () => setDialogState(() => selectedIcon = icon),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryColor.withValues(alpha: 0.2)
                                : (isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9)),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                            ),
                          ),
                          child: Text(icon, style: const TextStyle(fontSize: 18)),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isNotEmpty) {
                      ref.read(setlistProvider(currentKey).notifier).addCategory(
                            name,
                            icon: selectedIcon,
                          );
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Add Category'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openSongPickerModal(BuildContext context, String currentKey, String categoryId, String categoryName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _SongPickerModal(
          categoryName: categoryName,
          onSongSelected: (song, youtubeUrl) {
            ref.read(setlistProvider(currentKey).notifier).addSongToCategory(
                  categoryId,
                  song,
                  youtubeUrl: youtubeUrl,
                );
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added "${song.title}" to $categoryName! 🎵'),
                backgroundColor: const Color(0xFF10B981),
                duration: const Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveSetlist(String currentKey) async {
    setState(() => _isSaving = true);
    final user = ref.read(authProvider);

    try {
      final notifier = ref.read(setlistProvider(currentKey).notifier);
      if (_titleController.text.trim().isNotEmpty) {
        notifier.updateTitle(_titleController.text.trim());
      }
      if (_selectedEventId != null) {
        notifier.updateEvent(_selectedEventId!, _selectedEventTitle, _selectedEventDate);
      }

      final saved = await notifier.saveSetlist(createdBy: user?.name ?? 'Worship Leader');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Saved "${saved.title}" with ${saved.songCount} songs! 🎶',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
          ),
        );

        if (context.canPop()) {
          context.pop();
        } else {
          context.go('/dashboard');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save setlist: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveKey = widget.eventId.isNotEmpty ? widget.eventId : (_selectedEventId ?? 'new_setlist');
    final setlist = ref.watch(setlistProvider(effectiveKey));
    final eventsAsync = ref.watch(eventsStreamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_titleController.text.isEmpty && setlist.title.isNotEmpty) {
      _titleController.text = setlist.title;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Setlist Builder',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: ElevatedButton.icon(
              onPressed: _isSaving ? null : () => _saveSetlist(effectiveKey),
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_rounded, size: 18),
              label: Text(
                'Save Setlist',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Setlist Title TextField
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Setlist Title',
                hintText: 'e.g. Sunday Morning Praise Song List',
                prefixIcon: const Icon(Icons.playlist_play_rounded, size: 22),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (val) {
                _isTitleUserEdited = true;
                ref.read(setlistProvider(effectiveKey).notifier).updateTitle(val);
              },
            ),
            const SizedBox(height: 14),

            // 2. Select Upcoming Event Dropdown
            eventsAsync.when(
              data: (events) {
                if (events.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedEventId != null && events.any((e) => e.id == _selectedEventId)
                          ? _selectedEventId
                          : null,
                      hint: Text(
                        'Select Associated Service / Event (Optional)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                        ),
                      ),
                      icon: const Icon(Icons.calendar_today_rounded, size: 18),
                      items: events.map((event) {
                        return DropdownMenuItem<String>(
                          value: event.id,
                          child: Text(
                            '📅 ${event.title} (${event.location})',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          final selected = events.firstWhere((e) => e.id == val);
                          setState(() {
                            _selectedEventId = selected.id;
                            _selectedEventTitle = selected.title;
                            _selectedEventDate = selected.dateTime;
                            if (!_isTitleUserEdited || _titleController.text.trim().isEmpty) {
                              _titleController.text = '${selected.title} Song List';
                              ref.read(setlistProvider(effectiveKey).notifier).updateTitle(_titleController.text);
                            }
                          });
                          ref.read(setlistProvider(effectiveKey).notifier).updateEvent(
                                selected.id,
                                selected.title,
                                selected.dateTime,
                              );
                        }
                      },
                    ),
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 20),

            // 3. Dynamic Categories Header & List
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Song Categories (${setlist.songCount} Total)',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openAddCategoryDialog(context, effectiveKey),
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(
                    '+ Add Category',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primaryColor,
                    side: const BorderSide(color: AppTheme.primaryColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Loop through each category
            ...setlist.categories.map((category) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 20.0),
                child: _DynamicSetlistSection(
                  category: category,
                  onAddSong: () => _openSongPickerModal(context, effectiveKey, category.id, category.name),
                  onRemoveSong: (index) {
                    ref.read(setlistProvider(effectiveKey).notifier).removeSongFromCategory(category.id, index);
                  },
                  onReorder: (oldIdx, newIdx) {
                    ref.read(setlistProvider(effectiveKey).notifier).reorderSongsInCategory(category.id, oldIdx, newIdx);
                  },
                  onDeleteCategory: () {
                    ref.read(setlistProvider(effectiveKey).notifier).removeCategory(category.id);
                  },
                ),
              );
            }),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _DynamicSetlistSection extends StatelessWidget {
  final SetlistCategory category;
  final VoidCallback onAddSong;
  final ValueChanged<int> onRemoveSong;
  final ReorderCallback onReorder;
  final VoidCallback onDeleteCategory;

  const _DynamicSetlistSection({
    required this.category,
    required this.onAddSong,
    required this.onRemoveSong,
    required this.onReorder,
    required this.onDeleteCategory,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isFast = category.name.toLowerCase().contains('fast');
    final isSlow = category.name.toLowerCase().contains('slow');
    final isCustom = !isFast && !isSlow;

    final badgeColor = isFast
        ? const Color(0xFFEAB308)
        : isSlow
            ? const Color(0xFF8B5CF6)
            : const Color(0xFF10B981);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              children: [
                Text(category.icon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.cleanName,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${category.songs.length} Songs',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: badgeColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline_rounded, color: AppTheme.primaryColor),
                  tooltip: 'Add Song',
                  onPressed: onAddSong,
                ),
                if (isCustom)
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 20),
                    tooltip: 'Delete Category',
                    onPressed: onDeleteCategory,
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Songs List
          if (category.songs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.music_note_outlined, size: 36, color: Color(0xFF94A3B8)),
                    const SizedBox(height: 8),
                    Text(
                      'No songs added to this category yet',
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.textSlate),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onAddSong,
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('+ Add Song'),
                    ),
                  ],
                ),
              ),
            )
          else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: category.songs.length,
              onReorder: onReorder,
              itemBuilder: (context, index) {
                final song = category.songs[index];
                return ListTile(
                  key: ValueKey('${song.id}_$index'),
                  leading: CircleAvatar(
                    radius: 14,
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                    child: Text(
                      '${index + 1}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  subtitle: Text(
                    '${song.artist} • Key of ${song.originalKey}${song.bpm != null ? " • ${song.bpm} BPM" : ""}',
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFEF4444), size: 20),
                        onPressed: () => onRemoveSong(index),
                      ),
                      const Icon(Icons.drag_handle_rounded, color: Color(0xFF94A3B8)),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SongPickerModal extends ConsumerStatefulWidget {
  final String categoryName;
  final void Function(Song song, String? youtubeUrl) onSongSelected;

  const _SongPickerModal({
    required this.categoryName,
    required this.onSongSelected,
  });

  @override
  ConsumerState<_SongPickerModal> createState() => _SongPickerModalState();
}

class _SongPickerModalState extends ConsumerState<_SongPickerModal> {
  final _searchController = TextEditingController();
  final _youtubeController = TextEditingController();
  Song? _selectedSong;

  @override
  void dispose() {
    _searchController.dispose();
    _youtubeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Add to ${widget.categoryName}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Field
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Search songs by title or artist...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (val) {
              ref.read(searchQueryProvider.notifier).state = val;
            },
          ),
          const SizedBox(height: 14),

          // Songs List
          Expanded(
            child: filteredSongsAsync.when(
              data: (songs) {
                if (songs.isEmpty) {
                  return Center(
                    child: Text(
                      'No songs found. Add songs via Song Library!',
                      style: GoogleFonts.plusJakartaSans(color: AppTheme.textSlate),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: songs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final song = songs[index];
                    final isSelected = _selectedSong?.id == song.id;

                    return ListTile(
                      tileColor: isSelected
                          ? AppTheme.primaryColor.withValues(alpha: 0.1)
                          : Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      title: Text(
                        song.title,
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Text(
                        '${song.artist} • Key: ${song.originalKey}${song.bpm != null ? " • ${song.bpm} BPM" : ""}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                      ),
                      trailing: ElevatedButton(
                        onPressed: () {
                          widget.onSongSelected(song, _youtubeController.text.trim());
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Add'),
                      ),
                      onTap: () {
                        setState(() => _selectedSong = song);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
            ),
          ),
        ],
      ),
    );
  }
}
