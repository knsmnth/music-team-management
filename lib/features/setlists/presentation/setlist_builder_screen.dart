import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../notifications/domain/providers/notification_providers.dart';
import '../../notifications/domain/services/schedule_notification_service.dart';
import '../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../song_library/domain/entities/song.dart';
import '../../song_library/domain/providers/song_library_providers.dart';
import '../data/repositories/setlist_repository_impl.dart';
import '../domain/entities/setlist.dart';
import '../domain/providers/setlist_provider.dart';
import '../domain/services/youtube_metadata_service.dart';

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

  void _openAddVideoModal(BuildContext context, String currentKey) {
    final urlController = TextEditingController();
    final titleController = TextEditingController();
    bool isFetching = false;
    String? previewThumbnail;
    String? previewTitle;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return StatefulBuilder(
          builder: (context, setModalState) {
            void checkUrl(String url) async {
              final videoId = YoutubeMetadataService.extractVideoId(url);
              if (videoId != null && videoId.isNotEmpty) {
                setModalState(() {
                  isFetching = true;
                  previewThumbnail = YoutubeMetadataService.getThumbnailUrl(videoId);
                });
                final title = await YoutubeMetadataService.fetchVideoTitle(url);
                if (mounted) {
                  setModalState(() {
                    isFetching = false;
                    previewTitle = title;
                    if (titleController.text.trim().isEmpty) {
                      titleController.text = title;
                    }
                  });
                }
              } else {
                setModalState(() {
                  previewThumbnail = null;
                  previewTitle = null;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.smart_display_rounded, color: Color(0xFFFF0000), size: 24),
                            const SizedBox(width: 8),
                            Text(
                              'Add Reference YouTube Link',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppTheme.textLight : AppTheme.textDark,
                              ),
                            ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Paste video links so musicians can hear the songs beforehand.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: urlController,
                      autofocus: true,
                      onChanged: checkUrl,
                      decoration: InputDecoration(
                        labelText: 'YouTube Video URL',
                        hintText: 'https://www.youtube.com/watch?v=...',
                        prefixIcon: const Icon(Icons.link_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Video Title (Optional)',
                        hintText: 'e.g. Way Maker - Live Acoustic',
                        prefixIcon: const Icon(Icons.title_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (previewThumbnail != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Image.network(
                                    previewThumbnail!,
                                    width: 80,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      width: 80,
                                      height: 50,
                                      color: const Color(0xFF1E293B),
                                      child: const Icon(Icons.movie_rounded, color: Colors.white),
                                    ),
                                  ),
                                  const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 24),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                isFetching
                                    ? 'Fetching title...'
                                    : (previewTitle ?? 'YouTube Reference'),
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            final rawUrl = urlController.text.trim();
                            if (rawUrl.isEmpty) return;

                            final user = ref.read(authProvider);
                            final attachment = await YoutubeMetadataService.createAttachmentFromUrl(
                              rawUrl,
                              customTitle: titleController.text.trim().isNotEmpty
                                  ? titleController.text.trim()
                                  : null,
                              addedBy: user?.name ?? 'Leader',
                            );

                            ref.read(setlistProvider(currentKey).notifier).addVideoAttachment(attachment);

                            if (context.mounted) {
                              Navigator.pop(context);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Add Video'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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

  Future<void> _saveSetlist(String currentKey, Setlist setlist, AsyncValue<List<dynamic>> eventsAsync) async {
    setState(() => _isSaving = true);
    final user = ref.read(authProvider);

    try {
      final notifier = ref.read(setlistProvider(currentKey).notifier);
      if (_titleController.text.trim().isNotEmpty) {
        notifier.updateTitle(_titleController.text.trim());
      }
      
      final effectiveEventId = _selectedEventId ?? (widget.eventId.isNotEmpty && widget.eventId != 'new' ? widget.eventId : null);
      if (effectiveEventId != null && effectiveEventId.isNotEmpty) {
        String eventTitle = _selectedEventTitle;
        DateTime? eventDate = _selectedEventDate;
        
        if (eventTitle.isEmpty && eventsAsync.hasValue && eventsAsync.value != null) {
          for (final ev in eventsAsync.value!) {
            if (ev.id == effectiveEventId) {
              eventTitle = ev.title;
              eventDate = ev.dateTime;
              break;
            }
          }
        }
        if (eventTitle.isEmpty && setlist.eventTitle.isNotEmpty) {
          eventTitle = setlist.eventTitle;
          eventDate = setlist.eventDate;
        }
        notifier.updateEvent(effectiveEventId, eventTitle, eventDate);
      }

      final saved = await notifier.saveSetlist(createdBy: user?.name ?? 'Worship Leader');

      // Notify assigned/role-matched team members when a setlist is added to an event
      if (saved.eventId.isNotEmpty) {
        await ref.read(scheduleNotificationServiceProvider).notifySetlistAdded(saved);
        ref.read(notificationsRefreshTriggerProvider.notifier).state++;
      }

      // Trigger global setlist refresh across EventDetailPage, Dashboard, and Gallery
      ref.read(setlistsRefreshTriggerProvider.notifier).state++;
      ref.invalidate(allSetlistsProvider);
      if (saved.id.isNotEmpty) {
        ref.invalidate(setlistByIdProvider(saved.id));
      }
      if (saved.eventId.isNotEmpty) {
        ref.invalidate(setlistByEventIdProvider(saved.eventId));
      }
      if (_selectedEventId != null && _selectedEventId!.isNotEmpty) {
        ref.invalidate(setlistByEventIdProvider(_selectedEventId!));
      }
      if (widget.eventId.isNotEmpty) {
        ref.invalidate(setlistByEventIdProvider(widget.eventId));
      }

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

    // Automatically sync Setlist Title with associated Event title
    final matchingEvent = eventsAsync.value?.where((e) =>
        e.id == _selectedEventId ||
        e.id == widget.eventId ||
        e.id == setlist.eventId).firstOrNull;

    if (!_isTitleUserEdited) {
      if (matchingEvent != null && matchingEvent.title.isNotEmpty) {
        final expectedTitle = '${matchingEvent.title} Song List';
        if (_titleController.text.isEmpty ||
            _titleController.text == 'Sunday Service Song List' ||
            _titleController.text != expectedTitle) {
          _titleController.text = expectedTitle;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ref.read(setlistProvider(effectiveKey).notifier).updateTitle(expectedTitle);
            }
          });
        }
      } else if (_titleController.text.isEmpty && setlist.title.isNotEmpty) {
        _titleController.text = setlist.title;
      }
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
              onPressed: _isSaving ? null : () => _saveSetlist(effectiveKey, setlist, eventsAsync),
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
                            _isTitleUserEdited = false;
                            _titleController.text = '${selected.title} Song List';
                          });
                          ref.read(setlistProvider(effectiveKey).notifier).updateTitle(_titleController.text);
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

            // 3. Reference YouTube Recordings Section in Builder
            _buildReferenceVideosSection(context, effectiveKey, setlist, isDark),
            const SizedBox(height: 20),

            // 4. Dynamic Categories Header & List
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
            // Reorderable Categories List
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: setlist.categories.length,
              onReorder: (oldIdx, newIdx) {
                ref.read(setlistProvider(effectiveKey).notifier).reorderCategories(oldIdx, newIdx);
              },
              itemBuilder: (context, catIndex) {
                final category = setlist.categories[catIndex];
                return Container(
                  key: ValueKey('cat_card_${category.id}_$catIndex'),
                  margin: const EdgeInsets.only(bottom: 20.0),
                  child: _DynamicSetlistSection(
                    category: category,
                    categoryIndex: catIndex,
                    totalCategories: setlist.categories.length,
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
              },
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildReferenceVideosSection(BuildContext context, String currentKey, Setlist setlist, bool isDark) {
    final videos = setlist.videoAttachments;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.smart_display_rounded, color: Color(0xFFFF0000), size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'Reference Audio / YouTube Videos',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF0000).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${videos.length}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFFF0000),
                      ),
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => _openAddVideoModal(context, currentKey),
                icon: const Icon(Icons.add_rounded, size: 14),
                label: const Text('Add Link'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.primaryColor,
                  side: const BorderSide(color: AppTheme.primaryColor),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Attach multiple YouTube recordings for team practice & reference.',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
          ),
          const SizedBox(height: 10),

          if (videos.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                'No YouTube reference videos attached yet.',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, fontStyle: FontStyle.italic, color: AppTheme.textSlate),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final video = videos[index];
                final thumbnail = video.thumbnailUrl ??
                    (video.videoId != null
                        ? YoutubeMetadataService.getThumbnailUrl(video.videoId!)
                        : null);

                return Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    children: [
                      if (thumbnail != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Image.network(
                                thumbnail,
                                width: 70,
                                height: 44,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 70,
                                  height: 44,
                                  color: const Color(0xFF1E293B),
                                  child: const Icon(Icons.movie_rounded, color: Colors.white, size: 20),
                                ),
                              ),
                              Container(
                                width: 70,
                                height: 44,
                                color: Colors.black.withValues(alpha: 0.25),
                              ),
                              const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 20),
                            ],
                          ),
                        ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          video.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark ? AppTheme.textLight : AppTheme.textDark,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Color(0xFFEF4444), size: 18),
                        onPressed: () {
                          ref.read(setlistProvider(currentKey).notifier).removeVideoAttachment(video.id);
                        },
                      ),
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

class _DynamicSetlistSection extends StatelessWidget {
  final SetlistCategory category;
  final int categoryIndex;
  final int totalCategories;
  final VoidCallback onAddSong;
  final ValueChanged<int> onRemoveSong;
  final ReorderCallback onReorder;
  final VoidCallback onDeleteCategory;

  const _DynamicSetlistSection({
    required this.category,
    this.categoryIndex = 0,
    this.totalCategories = 1,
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
          // Section Header with Reorder Drag Handle
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
            child: Row(
              children: [
                if (totalCategories > 1)
                  ReorderableDragStartListener(
                    index: categoryIndex,
                    child: const Padding(
                      padding: EdgeInsets.only(right: 8.0),
                      child: Icon(Icons.drag_indicator_rounded, color: AppTheme.textSlate, size: 22),
                    ),
                  ),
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
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline, color: AppTheme.primaryColor, size: 22),
                  onPressed: onAddSong,
                  tooltip: 'Add Song',
                ),
                if (isCustom)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
                    onPressed: onDeleteCategory,
                    tooltip: 'Delete Category',
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Reorderable Song List
          if (category.songs.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Center(
                child: Column(
                  children: [
                    Text(
                      'No songs added to this category yet.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.textSlate),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onAddSong,
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: const Text('Add Song'),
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
                  key: ValueKey('${category.id}_${song.id}_$index'),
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
  late final ScrollController _onlineScrollController;
  bool _isOnline = false;
  Song? _selectedSong;

  @override
  void initState() {
    super.initState();
    _onlineScrollController = ScrollController();
    _onlineScrollController.addListener(_onOnlineScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _onlineScrollController.removeListener(_onOnlineScroll);
    _onlineScrollController.dispose();
    super.dispose();
  }

  void _onOnlineScroll() {
    if (_onlineScrollController.hasClients) {
      final maxScroll = _onlineScrollController.position.maxScrollExtent;
      final currentScroll = _onlineScrollController.position.pixels;
      if (maxScroll - currentScroll <= 250) {
        ref.read(onlineSongsPaginationProvider.notifier).fetchNextPage();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredSongsAsync = ref.watch(filteredSongsProvider);
    final onlinePagination = ref.watch(onlineSongsPaginationProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.85,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Modal Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Add to ${widget.categoryName}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Search Field
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: _isOnline
                  ? 'Search online worship catalog by title/artist...'
                  : 'Search saved library by title or artist...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onChanged: (val) {
              ref.read(searchQueryProvider.notifier).state = val;
              ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(val);
            },
          ),
          const SizedBox(height: 12),

          // Source Toggle: "Saved Songs" vs "Search Online"
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _isOnline = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: !_isOnline
                            ? (isDark ? const Color(0xFF334155) : Colors.white)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: !_isOnline ? AppTheme.cardShadow : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.library_music_rounded,
                            size: 16,
                            color: !_isOnline ? AppTheme.primaryColor : AppTheme.textSlate,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Saved Songs',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: !_isOnline
                                  ? (isDark ? Colors.white : AppTheme.primaryColor)
                                  : AppTheme.textSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _isOnline = true);
                      ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(_searchController.text.trim());
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _isOnline
                            ? (isDark ? const Color(0xFF334155) : Colors.white)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: _isOnline ? AppTheme.cardShadow : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 16,
                            color: _isOnline ? AppTheme.primaryColor : AppTheme.textSlate,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Search Online',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _isOnline
                                  ? (isDark ? Colors.white : AppTheme.primaryColor)
                                  : AppTheme.textSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Content List based on selected tab
          Expanded(
            child: _isOnline
                ? _buildOnlineList(context, onlinePagination, isDark)
                : _buildSavedList(context, filteredSongsAsync, isDark),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildSavedList(
    BuildContext context,
    AsyncValue<List<Song>> filteredSongsAsync,
    bool isDark,
  ) {
    return filteredSongsAsync.when(
      data: (songs) {
        if (songs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.music_off_rounded, size: 40, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 8),
                  Text(
                    'No saved songs found',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try searching the online worship catalog instead.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _isOnline = true);
                      ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(_searchController.text.trim());
                    },
                    icon: const Icon(Icons.public_rounded, size: 16),
                    label: const Text('Search Online Catalog'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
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
                  widget.onSongSelected(song, null);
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
    );
  }

  Widget _buildOnlineList(
    BuildContext context,
    OnlineSongsPaginationState onlinePagination,
    bool isDark,
  ) {
    if (onlinePagination.isLoadingFirstPage) {
      return const ShimmerListLoading(itemCount: 6);
    }

    if (onlinePagination.errorMessage != null && onlinePagination.songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 40, color: Color(0xFFEF4444)),
              const SizedBox(height: 8),
              Text(
                'Could not load online songs',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () => ref.read(onlineSongsPaginationProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (onlinePagination.songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.search_off_rounded, size: 40, color: Color(0xFF94A3B8)),
              const SizedBox(height: 8),
              Text(
                'No online songs found',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Try searching for another title, artist, or keyword.',
                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _onlineScrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: onlinePagination.songs.length + (onlinePagination.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        if (index == onlinePagination.songs.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final song = onlinePagination.songs[index];
        final isSelected = _selectedSong?.id == song.id;

        return ListTile(
          tileColor: isSelected
              ? AppTheme.primaryColor.withValues(alpha: 0.1)
              : Colors.transparent,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
            child: const Icon(Icons.public_rounded, size: 16, color: AppTheme.primaryColor),
          ),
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
              widget.onSongSelected(song, null);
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
  }
}
