import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/responsive/adaptive_modal.dart';
import '../../../../core/responsive/responsive_breakpoints.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/pending_role_access_gate.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/providers/profile_provider.dart';
import '../../../song_library/data/repositories/song_repository_impl.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../../song_library/domain/providers/song_library_providers.dart';
import '../../../song_library/domain/services/chord_transposer.dart';
import '../../../song_library/domain/services/song_youtube_helper.dart';
import '../../../song_library/presentation/pages/song_detail_page.dart';
import '../../data/repositories/setlist_repository_impl.dart';
import '../../domain/entities/setlist.dart';
import '../../domain/providers/setlist_provider.dart';
import '../../domain/services/youtube_metadata_service.dart';
import '../setlist_builder_screen.dart';

class SetlistDetailPage extends ConsumerStatefulWidget {
  final String setlistId;

  const SetlistDetailPage({super.key, required this.setlistId});

  @override
  ConsumerState<SetlistDetailPage> createState() => _SetlistDetailPageState();
}

class _SetlistDetailPageState extends ConsumerState<SetlistDetailPage> {
  Song? _emceeOpeningSong;
  bool _recordedView = false;
  Setlist? _optimisticSetlist;
  Future<void> _transposeSaveQueue = Future.value();

  Future<void> _persistSetlistSongTranspose({
    required Setlist setlist,
    required String categoryId,
    required int songIndex,
    required int newOffset,
  }) async {
    final builderKey =
        setlist.eventId.isNotEmpty ? setlist.eventId : setlist.id;
    final base =
        (_optimisticSetlist != null && _optimisticSetlist!.id == setlist.id)
            ? _optimisticSetlist!
            : setlist;
    final updated = base.withSongTransposeOffset(
      categoryId: categoryId,
      songIndex: songIndex,
      transposeOffset: newOffset,
    );
    _optimisticSetlist = updated;
    if (mounted) {
      setState(() {});
    }

    // Keep any open SetlistBuilder provider in sync for this setlist
    ref
        .read(setlistProvider(builderKey).notifier)
        .updateSongTransposeOffset(categoryId, songIndex, newOffset);

    // Serialize saves so rapid +/- taps persist in strict order without racing
    _transposeSaveQueue = _transposeSaveQueue.then((_) async {
      try {
        final saved =
            await ref.read(setlistRepositoryProvider).saveSetlist(updated);
        _optimisticSetlist = saved;
        ref.read(setlistsRefreshTriggerProvider.notifier).state++;
        ref.invalidate(setlistByIdProvider(saved.id));
        if (widget.setlistId != saved.id) {
          ref.invalidate(setlistByIdProvider(widget.setlistId));
        }
        if (saved.eventId.isNotEmpty) {
          ref.invalidate(setlistByEventIdProvider(saved.eventId));
        }
        if (mounted) {
          setState(() {});
        }
      } catch (_) {
        // Retain local optimistic update even if offline
      }
    });
    await _transposeSaveQueue;
  }

  void _openSetlistSong({
    required BuildContext context,
    required Setlist setlist,
    required SetlistCategory category,
    required int songIndex,
    required Song song,
  }) {
    final scopeKey =
        'setlist:${setlist.id}:${category.id}:$songIndex:${song.id}';

    // Build ordered queue across all categories for Previous / Next stage navigation
    final queue = <SetlistSongQueueEntry>[];
    int initialQueueIndex = 0;
    for (final cat in setlist.categories) {
      for (int i = 0; i < cat.songs.length; i++) {
        if (cat.id == category.id && i == songIndex) {
          initialQueueIndex = queue.length;
        }
        final entrySong = cat.songs[i];
        final entryVideos = setlist.videoAttachments
            .where((v) => v.matchesSong(entrySong))
            .toList();
        queue.add(
          SetlistSongQueueEntry(
            categoryId: cat.id,
            categoryName: cat.cleanName,
            songIndex: i,
            song: entrySong,
            videoAttachments: entryVideos,
            onTransposeChanged: (newOffset) => _persistSetlistSongTranspose(
              setlist: setlist,
              categoryId: cat.id,
              songIndex: i,
              newOffset: newOffset,
            ),
          ),
        );
      }
    }

    final initialVideos = setlist.videoAttachments
        .where((v) => v.matchesSong(song))
        .toList();

    // Push directly onto the root Navigator so setlist-scoped callbacks always
    // survive hot reloads without relying on a cached GoRouter route table.
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => SongDetailPage(
          songId: song.id,
          initialSong: song,
          setlistTransposeScopeKey: scopeKey,
          setlistTitle: setlist.title,
          onTransposeChanged: (newOffset) => _persistSetlistSongTranspose(
            setlist: setlist,
            categoryId: category.id,
            songIndex: songIndex,
            newOffset: newOffset,
          ),
          setlistQueue: queue,
          initialQueueIndex: initialQueueIndex,
          setlistVideoAttachments: initialVideos,
        ),
      ),
    );
  }

  bool _canDeleteSetlist(Setlist setlist, UserProfile? currentUser) {
    if (currentUser == null) return false;
    if (currentUser.isMusicDirector == true || currentUser.isAdmin == true) {
      return true;
    }
    if (setlist.createdBy.isNotEmpty &&
        (setlist.createdBy == currentUser.id ||
            setlist.createdBy == currentUser.name ||
            setlist.createdBy == currentUser.email)) {
      return true;
    }
    return false;
  }

  Future<void> _confirmDeleteSetlist(BuildContext context, Setlist setlist) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              const Icon(Icons.delete_forever_rounded, color: Color(0xFFEF4444), size: 26),
              const SizedBox(width: 8),
              Text(
                'Delete Setlist',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 18),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to delete "${setlist.title}"? This action cannot be undone.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(
                'Cancel',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: AppTheme.textSlate),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: Text(
                'Delete',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      final scaffoldMessenger = ScaffoldMessenger.of(this.context);
      final router = GoRouter.of(this.context);
      try {
        await ref.read(setlistRepositoryProvider).deleteSetlist(setlist.id);
        ref.read(setlistsRefreshTriggerProvider.notifier).state++;
        scaffoldMessenger.showSnackBar(
          const SnackBar(
            content: Text('Setlist deleted successfully.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Color(0xFF10B981),
          ),
        );
        if (router.canPop()) {
          router.pop();
        } else {
          router.go('/dashboard');
        }
      } catch (e) {
        scaffoldMessenger.showSnackBar(
          SnackBar(
            content: Text('Failed to delete setlist: $e'),
            backgroundColor: const Color(0xFFEF4444),
          ),
        );
      }
    }
  }

  void _showViewersHistoryModal(BuildContext context, List<SetlistViewer> viewers, bool isDark) {
    final displayViewers = viewers.isNotEmpty
        ? viewers
        : [
            SetlistViewer(
              userId: 'demo_1',
              name: 'Alex (Director)',
              role: 'Music Director',
              avatarUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
              viewedAt: DateTime.now().subtract(const Duration(minutes: 15)),
            ),
            SetlistViewer(
              userId: 'demo_2',
              name: 'Sarah Smith',
              role: 'Worship Leader',
              avatarUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
              viewedAt: DateTime.now().subtract(const Duration(hours: 1)),
            ),
            SetlistViewer(
              userId: 'demo_3',
              name: 'David Lee',
              role: 'Musician (Keys)',
              avatarUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
              viewedAt: DateTime.now().subtract(const Duration(hours: 3)),
            ),
          ];

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 500,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141C2F) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Team Views History',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: displayViewers.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: isDark ? const Color(0xFF23304A) : const Color(0xFFF1F5F9),
                  ),
                  itemBuilder: (context, index) {
                    final viewer = displayViewers[index];
                    final allProfiles = ref.watch(allProfilesProvider).value;
                    final fresh = allProfiles?.firstWhere(
                      (p) => p.id == viewer.userId || p.name.trim().toLowerCase() == viewer.name.trim().toLowerCase(),
                      orElse: () => UserProfile(id: viewer.userId, name: viewer.name, email: '', roles: const {}, profileImageUrl: viewer.avatarUrl),
                    );
                    final avatarToUse = fresh?.profileImageUrl ?? viewer.avatarUrl;
                    final dateStr = DateFormat('MMM d • h:mm a').format(viewer.viewedAt);

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10.0),
                      child: Row(
                        children: [
                          UserAvatarView(
                            avatarUrl: avatarToUse,
                            name: viewer.name,
                            radius: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      viewer.name,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        viewer.role,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Viewed $dateStr',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: AppTheme.textSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 18),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openEmceeOpeningSongPicker() {
    final songsAsync = ref.read(allSongsProvider);
    final songs = songsAsync.value ?? [];

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 540,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          height: adaptiveModalHeight(context, phoneFactor: 0.7, maxDesktopHeight: 600),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141C2F) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Select Emcee Opening Song',
                    style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.pop(context)),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.separated(
                  itemCount: songs.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final song = songs[index];
                    return ListTile(
                      title: Text(song.title, style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        '${song.artist} • Key: ${song.originalKey}',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12),
                      ),
                      onTap: () {
                        setState(() {
                          _emceeOpeningSong = song;
                        });
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Added "${song.title}" as Emcee Opening Song!'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Opens dialog for adding a reference YouTube video to the setlist
  void _openAddVideoModal(BuildContext context, Setlist setlist, UserProfile? currentUser) {
    final urlController = TextEditingController();
    final titleController = TextEditingController();

    final lineupSongs = <Song>[];
    final seenSongIds = <String>{};
    for (final s in setlist.allSongs) {
      if (seenSongIds.add(s.id)) {
        lineupSongs.add(s);
      }
    }

    String? selectedSongId =
        lineupSongs.length == 1 ? lineupSongs.first.id : null;
    bool saveToLibrary = false;
    bool isFetching = false;
    bool isSubmitting = false;
    String? songValidationError;
    String? urlValidationError;
    String? previewThumbnail;
    String? previewTitle;

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 560,
      builder: (sheetContext) {
        final isDark = Theme.of(sheetContext).brightness == Brightness.dark;

        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            void checkUrl(String url) async {
              final videoId = YoutubeMetadataService.extractVideoId(url);
              if (videoId != null && videoId.isNotEmpty) {
                setModalState(() {
                  urlValidationError = null;
                  isFetching = true;
                  previewThumbnail = YoutubeMetadataService.getThumbnailUrl(videoId);
                });
                final title = await YoutubeMetadataService.fetchVideoTitle(url);
                if (mounted && sheetContext.mounted) {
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
                  urlValidationError = null;
                  previewThumbnail = null;
                  previewTitle = null;
                });
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalContext).viewInsets.bottom,
              ),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF141C2F) : Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(Icons.smart_display_rounded, color: Color(0xFFFF0000), size: 24),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      'Add YouTube Reference Video',
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 17,
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Assign a YouTube recording to a lineup song so team members can open it from the lyrics.',
                          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                        ),
                        const SizedBox(height: 14),

                        // Required Song Assignment
                        if (lineupSongs.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.16 : 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.info_outline_rounded, size: 18, color: Color(0xFFD97706)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Add at least one song to the Song Lineup first so you can assign this YouTube link to it.',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark ? const Color(0xFFFDE68A) : const Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          DropdownButtonFormField<String>(
                            initialValue: selectedSongId,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: 'Assign to Song *',
                              prefixIcon: const Icon(Icons.music_note_rounded, size: 18),
                              errorText: songValidationError,
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            ),
                            items: lineupSongs
                                .map(
                                  (s) => DropdownMenuItem<String>(
                                    value: s.id,
                                    child: Text(
                                      s.artist.trim().isNotEmpty ? '${s.title} • ${s.artist}' : s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              setModalState(() {
                                selectedSongId = val;
                                songValidationError = null;
                              });
                            },
                          ),
                        const SizedBox(height: 12),

                        // YouTube URL Input
                        TextField(
                          controller: urlController,
                          autofocus: lineupSongs.isNotEmpty,
                          enabled: lineupSongs.isNotEmpty,
                          onChanged: checkUrl,
                          decoration: InputDecoration(
                            labelText: 'YouTube Video URL *',
                            hintText: 'https://www.youtube.com/watch?v=... or youtu.be/...',
                            errorText: urlValidationError,
                            prefixIcon: const Icon(Icons.link_rounded),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Video Title Input
                        TextField(
                          controller: titleController,
                          enabled: lineupSongs.isNotEmpty,
                          decoration: InputDecoration(
                            labelText: 'Video Title (Optional)',
                            hintText: 'e.g. Way Maker (Live Worship Version)',
                            prefixIcon: const Icon(Icons.title_rounded),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Live Preview Card
                        if (previewThumbnail != null) ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0B1120) : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                              ),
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
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isFetching
                                            ? 'Fetching video details...'
                                            : (previewTitle ?? 'YouTube Reference'),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Ready to attach',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: const Color(0xFF10B981),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],

                        if (lineupSongs.isNotEmpty)
                          InkWell(
                            onTap: () => setModalState(() => saveToLibrary = !saveToLibrary),
                            borderRadius: BorderRadius.circular(10),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: Checkbox(
                                      value: saveToLibrary,
                                      activeColor: AppTheme.primaryColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      onChanged: (val) => setModalState(() => saveToLibrary = val ?? false),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Also save this link to My Song Library',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 18),

                        // Action Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: isSubmitting ? null : () => Navigator.pop(sheetContext),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: (lineupSongs.isEmpty || isSubmitting)
                                  ? null
                                  : () async {
                                      final rawUrl = urlController.text.trim();
                                      bool hasError = false;
                                      if (selectedSongId == null) {
                                        setModalState(() {
                                          songValidationError = 'Please assign this link to a song';
                                        });
                                        hasError = true;
                                      }
                                      if (rawUrl.isEmpty) {
                                        setModalState(() {
                                          urlValidationError = 'Please enter a YouTube URL';
                                        });
                                        hasError = true;
                                      }
                                      if (hasError) return;

                                      setModalState(() => isSubmitting = true);
                                      final assignedSong = lineupSongs.firstWhere(
                                        (s) => s.id == selectedSongId,
                                      );
                                      final customTitle = titleController.text.trim();

                                      final attachment = customTitle.isNotEmpty
                                          ? YoutubeMetadataService.createAttachmentSync(
                                              url: rawUrl,
                                              title: customTitle,
                                              songId: assignedSong.id,
                                              songTitle: assignedSong.title,
                                              addedBy: currentUser?.name ?? 'Team Member',
                                            )
                                          : await YoutubeMetadataService.createAttachmentFromUrl(
                                              rawUrl,
                                              songId: assignedSong.id,
                                              songTitle: assignedSong.title,
                                              addedBy: currentUser?.name ?? 'Team Member',
                                            );

                                      final updatedSetlist = setlist.copyWith(
                                        videoAttachments: [...setlist.videoAttachments, attachment],
                                      );

                                      final saved = await ref
                                          .read(setlistRepositoryProvider)
                                          .saveSetlist(updatedSetlist);
                                      _optimisticSetlist = saved;
                                      ref.read(setlistsRefreshTriggerProvider.notifier).state++;
                                      ref.invalidate(setlistByIdProvider(saved.id));

                                      if (saveToLibrary) {
                                        try {
                                          final songRepo = ref.read(songRepositoryProvider);
                                          final allLibSongs = await songRepo.getAllSongs();
                                          Song? existingLibSong;
                                          for (final candidate in allLibSongs) {
                                            if (candidate.id == assignedSong.id) {
                                              existingLibSong = candidate;
                                              break;
                                            }
                                          }
                                          final baseSong = existingLibSong ?? assignedSong.copyWith(isLocal: true);
                                          final updatedSong = SongYoutubeHelper.addLink(
                                            baseSong,
                                            SongYoutubeHelper.fromRawUrl(
                                              attachment.url,
                                              title: attachment.title,
                                              fallbackTitle: assignedSong.title,
                                            ),
                                          );
                                          await songRepo.addSongToLibrary(updatedSong);
                                          ref.read(libraryRefreshTriggerProvider.notifier).state++;
                                          ref.invalidate(allSongsProvider);
                                          ref.invalidate(filteredSongsProvider);
                                          ref.invalidate(songByIdProvider(assignedSong.id));
                                        } catch (_) {}
                                      }

                                      if (sheetContext.mounted) {
                                        Navigator.pop(sheetContext);
                                      }
                                      if (mounted) {
                                        setState(() {});
                                        ScaffoldMessenger.of(this.context).showSnackBar(
                                          SnackBar(
                                            content: Text('Attached "${attachment.title}" to setlist!'),
                                            backgroundColor: const Color(0xFF10B981),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    },
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Attach Video'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _removeVideoAttachment(Setlist setlist, SetlistVideoAttachment video) async {
    final updatedVideos = setlist.videoAttachments.where((v) => v.id != video.id).toList();
    final updatedSetlist = setlist.copyWith(videoAttachments: updatedVideos);

    await ref.read(setlistRepositoryProvider).saveSetlist(updatedSetlist);
    ref.read(setlistsRefreshTriggerProvider.notifier).state++;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Removed video reference "${video.title}".'),
          backgroundColor: const Color(0xFF334155),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider);
    if (currentUser != null && !currentUser.hasAssignedRole) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Setlist Details',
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
        ),
        body: const PendingRoleAccessGate(featureTitle: 'Setlist Details'),
      );
    }

    final setlistAsync = ref.watch(setlistByIdProvider(widget.setlistId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Setlist Details',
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
          setlistAsync.when(
            data: (setlist) {
              if (setlist == null) return const SizedBox.shrink();
              final canEdit = currentUser?.canCreateSetlist == true;
              final canDelete = _canDeleteSetlist(setlist, currentUser);

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (canEdit)
                    IconButton(
                      icon: const Icon(Icons.edit_rounded),
                      tooltip: 'Edit Setlist',
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SetlistBuilderScreen(
                              eventId: setlist.eventId.isNotEmpty ? setlist.eventId : setlist.id,
                            ),
                          ),
                        );
                      },
                    ),
                  if (canDelete)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444)),
                      tooltip: 'Delete Setlist',
                      onPressed: () => _confirmDeleteSetlist(context, setlist),
                    ),
                  const SizedBox(width: 8),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: setlistAsync.when(
        data: (loadedSetlist) {
          if (loadedSetlist == null) {
            return Center(
              child: Text(
                'Setlist not found',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, color: AppTheme.textSlate),
              ),
            );
          }

          final setlist = (_optimisticSetlist != null &&
                  _optimisticSetlist!.id == loadedSetlist.id &&
                  !loadedSetlist.updatedAt.isAfter(_optimisticSetlist!.updatedAt))
              ? _optimisticSetlist!
              : loadedSetlist;

          // Auto-record user viewing setlist
          if (!_recordedView && currentUser != null) {
            _recordedView = true;
            final roleName = currentUser.roles.isNotEmpty ? currentUser.roles.first.displayName : 'Member';
            final viewer = SetlistViewer(
              userId: currentUser.id,
              name: currentUser.name,
              role: roleName,
              avatarUrl: currentUser.profileImageUrl,
              viewedAt: DateTime.now(),
            );
            WidgetsBinding.instance.addPostFrameCallback((_) {
              ref.read(setlistRepositoryProvider).recordSetlistView(setlist.id, viewer);
            });
          }

          final dateStr = setlist.eventDate != null
              ? DateFormat('EEEE, MMMM d, yyyy').format(setlist.eventDate!)
              : 'Upcoming Service';

          final isWorshipLeader = currentUser?.isWorshipLeader == true;
          final isEmcee = currentUser?.isEmcee == true;
          final canEditVideos = currentUser?.canCreateSetlist == true || isWorshipLeader || currentUser?.isMusicDirector == true;
          final totalViewCount = setlist.viewers.isNotEmpty ? setlist.viewers.length : 3;

          return LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final gutter = ResponsiveBreakpoints.gutterForWidth(width);
              final isSplitDetail = width >= ResponsiveBreakpoints.splitWide;

              final summaryColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Setlist Creation Deadline Alert for Worship Leaders (hidden once all categories have songs)
                  if (!setlist.isComplete &&
                      (isWorshipLeader || currentUser?.isMusicDirector == true)) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.alarm_on_rounded, color: Color(0xFFEF4444), size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '⏰ Setlist Deadline Alert',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFFEF4444),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Worship Leaders must finalize setlist selections by 48 hours prior to service time.',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: isDark ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // Setlist Header Banner Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: isDark ? AppTheme.cardColorDark : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF10B981).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              setlist.status,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ),
                          Text(
                            '${setlist.songCount} Songs',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSlate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        setlist.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                      if (setlist.eventTitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.event_available_rounded, size: 16, color: AppTheme.primaryColor),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                '${setlist.eventTitle} • $dateStr',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: AppTheme.textSlate,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Divider(height: 1),
                      const SizedBox(height: 12),

                      // Setlist Viewer Profile Avatar History (Clickable to show full list)
                      InkWell(
                        onTap: () => _showViewersHistoryModal(context, setlist.viewers, isDark),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4.0),
                          child: Row(
                            children: [
                              Text(
                                'Viewed by team:',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppTheme.textSlate,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 10),
                              SizedBox(
                                height: 30,
                                child: Row(
                                  children: [
                                    if (setlist.viewers.isNotEmpty) ...[
                                      ...setlist.viewers.take(3).map(
                                            (v) => Padding(
                                              padding: const EdgeInsets.only(right: 4.0),
                                              child: _buildViewerAvatar(v.name, v.avatarUrl ?? ''),
                                            ),
                                          ),
                                    ] else ...[
                                      _buildViewerAvatar(
                                          'Pastor Alex', 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150'),
                                      const SizedBox(width: 4),
                                      _buildViewerAvatar(
                                          'Sarah Smith', 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150'),
                                      const SizedBox(width: 4),
                                      _buildViewerAvatar(
                                          'David Lee', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150'),
                                      const SizedBox(width: 4),
                                    ],
                                    const SizedBox(width: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '+$totalViewCount viewed',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Reference Videos & Audio Section Card
                _buildReferenceVideosSection(context, setlist, currentUser, canEditVideos, isDark),
                const SizedBox(height: 20),

                // Emcee Opening Song Card
                if (isEmcee || _emceeOpeningSong != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.mic_external_on_rounded, color: AppTheme.primaryColor, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Emcee Opening Song',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            if (isEmcee)
                              OutlinedButton.icon(
                                onPressed: _openEmceeOpeningSongPicker,
                                icon: const Icon(Icons.add, size: 14),
                                label: Text(_emceeOpeningSong == null ? 'Set Opening Song' : 'Change'),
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
                        const SizedBox(height: 8),
                        if (_emceeOpeningSong != null) ...[
                          Text(
                            _emceeOpeningSong!.title,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                          Text(
                            '${_emceeOpeningSong!.artist} • Key: ${_emceeOpeningSong!.originalKey}',
                            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                          ),
                        ] else ...[
                          Text(
                            'No Opening Song set by Emcee yet.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              color: AppTheme.textSlate,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                ],
              );

              final categoriesColumn = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Render each category with its songs (Deduplicated Clean Category Name)
                  ...setlist.categories.map((category) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.cardColorDark : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                      ),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${category.songs.length} Songs',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),

                        if (category.songs.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Center(
                              child: Text(
                                'No songs in this section',
                                style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                              ),
                            ),
                          )
                        else
                          Column(
                            children: [
                              for (int idx = 0; idx < category.songs.length; idx++)
                                Builder(
                                  builder: (context) {
                                    final song = category.songs[idx];
                                    return Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () => _openSetlistSong(
                                          context: context,
                                          setlist: setlist,
                                          category: category,
                                          songIndex: idx,
                                          song: song,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            border: idx < category.songs.length - 1
                                                ? Border(
                                                    bottom: BorderSide(
                                                      color: AppTheme.dividerColor(context),
                                                    ),
                                                  )
                                                : null,
                                          ),
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                radius: 14,
                                                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                                                child: Text(
                                                  '${idx + 1}',
                                                  style: GoogleFonts.plusJakartaSans(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppTheme.primaryColor,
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
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: GoogleFonts.plusJakartaSans(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 14,
                                                        color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Row(
                                                      children: [
                                                        Flexible(
                                                          child: Text(
                                                            song.artist,
                                                            maxLines: 1,
                                                            overflow: TextOverflow.ellipsis,
                                                            style: GoogleFonts.plusJakartaSans(
                                                              fontSize: 12,
                                                              color: AppTheme.textSlate,
                                                            ),
                                                          ),
                                                        ),
                                                        if (song.originalKey.trim().isNotEmpty) ...[
                                                          const SizedBox(width: 8),
                                                          _buildSongKeyBadge(context, song),
                                                        ],
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              const Icon(
                                                Icons.arrow_forward_ios_rounded,
                                                size: 14,
                                                color: Color(0xFF94A3B8),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                      ],
                    ),
                  );
                }),
                ],
              );

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(gutter),
                child: ResponsiveCenter(
                  maxWidth: isSplitDetail
                      ? ResponsiveBreakpoints.maxCanvasWidth
                      : ResponsiveBreakpoints.maxReadingWidth,
                  child: isSplitDetail
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 5, child: summaryColumn),
                            const SizedBox(width: 24),
                            Expanded(flex: 7, child: categoriesColumn),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            summaryColumn,
                            categoriesColumn,
                          ],
                        ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading setlist: $e')),
      ),
    );
  }

  /// Builds the Reference Videos & Audio Section Card
  Widget _buildReferenceVideosSection(
    BuildContext context,
    Setlist setlist,
    UserProfile? currentUser,
    bool canEdit,
    bool isDark,
  ) {
    final videos = setlist.videoAttachments;

    // Only show reference videos card if videos exist
    if (videos.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.cardColorDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
        ),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_display_rounded, color: Color(0xFFFF0000), size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Reference Audio & Videos',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : AppTheme.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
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
              ),
              if (canEdit) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _openAddVideoModal(context, setlist, currentUser),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add_rounded, size: 14, color: AppTheme.primaryColor),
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
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Listen to reference arrangements & practice tracks on YouTube.',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 12),

          Column(
            children: videos.asMap().entries.map((entry) {
              final index = entry.key;
              final video = entry.value;
              final assignedSongTitle = video.songTitle?.trim() ?? '';
              final thumbnail = video.thumbnailUrl ??
                  (video.videoId != null
                      ? YoutubeMetadataService.getThumbnailUrl(video.videoId!)
                      : 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=300');

              return Padding(
                padding: EdgeInsets.only(bottom: index == videos.length - 1 ? 0 : 10),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      final success = await YoutubeMetadataService.openVideo(video.url);
                      if (!success && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Could not open video URL: ${video.url}'),
                            backgroundColor: const Color(0xFFEF4444),
                          ),
                        );
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0B1120) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Thumbnail with YouTube Play Badge Overlay
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Image.network(
                                  thumbnail,
                                  width: 90,
                                  height: 56,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 90,
                                    height: 56,
                                    color: const Color(0xFF1E293B),
                                    child: const Icon(Icons.movie_rounded, color: Colors.white),
                                  ),
                                ),
                                Container(
                                  width: 90,
                                  height: 56,
                                  color: Colors.black.withValues(alpha: 0.25),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFF0000),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),

                          // Title, Assigned Song Pill, and Subtitle
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  video.title,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFF0000).withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'YOUTUBE',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFFFF0000),
                                        ),
                                      ),
                                    ),
                                    if (assignedSongTitle.isNotEmpty)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppTheme.primaryColor.withValues(
                                            alpha: isDark ? 0.2 : 0.1,
                                          ),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.music_note_rounded,
                                              size: 10,
                                              color: AppTheme.accentColor(context),
                                            ),
                                            const SizedBox(width: 3),
                                            Flexible(
                                              child: Text(
                                                assignedSongTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: GoogleFonts.plusJakartaSans(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.accentColor(context),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    else
                                      Text(
                                        'Tap to watch & listen',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: AppTheme.textSlate,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Delete / Remove action for authorized users
                          if (canEdit)
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFEF4444), size: 18),
                              tooltip: 'Remove Video',
                              onPressed: () => _removeVideoAttachment(setlist, video),
                            )
                          else
                            const Icon(Icons.open_in_new_rounded, color: Color(0xFF94A3B8), size: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSongKeyBadge(BuildContext context, Song song) {
    final originalKey = song.originalKey.trim();
    if (originalKey.isEmpty) {
      return const SizedBox.shrink();
    }

    final isDark = AppTheme.isDarkMode(context);
    final isTransposed = song.transposeOffset != 0;
    final effectiveKey = ChordTransposer.transposeKey(
      originalKey,
      song.transposeOffset,
    );

    final accentColor = isTransposed
        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED))
        : AppTheme.accentColor(context);
    final bgColor = isTransposed
        ? const Color(0xFF7C3AED).withValues(alpha: isDark ? 0.24 : 0.12)
        : AppTheme.primaryColor.withValues(alpha: isDark ? 0.20 : 0.10);
    final borderColor = const Color(0xFF7C3AED).withValues(
      alpha: isDark ? 0.55 : 0.35,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border: isTransposed ? Border.all(color: borderColor, width: 1) : null,
      ),
      child: Text(
        'Key $effectiveKey',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: isTransposed ? FontWeight.w800 : FontWeight.w700,
          color: accentColor,
        ),
      ),
    );
  }

  Widget _buildViewerAvatar(String name, String url, {String? userId}) {
    final allProfiles = ref.watch(allProfilesProvider).value;
    final fresh = allProfiles?.firstWhere(
      (p) => (userId != null && p.id == userId) || p.name.trim().toLowerCase() == name.trim().toLowerCase(),
      orElse: () => UserProfile(id: userId ?? '', name: name, email: '', roles: const {}, profileImageUrl: url),
    );
    final avatarToUse = (fresh?.profileImageUrl != null && fresh!.profileImageUrl!.isNotEmpty)
        ? fresh.profileImageUrl
        : (url.isNotEmpty ? url : null);

    return Tooltip(
      message: name,
      child: UserAvatarView(
        avatarUrl: avatarToUse,
        name: name,
        radius: 13,
        fontSize: 10,
      ),
    );
  }
}
