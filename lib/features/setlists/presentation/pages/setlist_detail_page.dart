import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/user_avatar_view.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../profile/domain/providers/profile_provider.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../../song_library/domain/providers/song_library_providers.dart';
import '../../data/repositories/setlist_repository_impl.dart';
import '../../domain/entities/setlist.dart';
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
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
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

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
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
                    color: isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9),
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

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
          height: MediaQuery.of(context).size.height * 0.7,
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
                              'Add YouTube Reference Video',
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
                      'Paste a YouTube recording link so team members can listen and practice.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                    ),
                    const SizedBox(height: 14),

                    // YouTube URL Input
                    TextField(
                      controller: urlController,
                      autofocus: true,
                      onChanged: checkUrl,
                      decoration: InputDecoration(
                        labelText: 'YouTube Video URL',
                        hintText: 'https://www.youtube.com/watch?v=... or youtu.be/...',
                        prefixIcon: const Icon(Icons.link_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Video Title Input
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Video Title / Song Description',
                        hintText: 'e.g. Way Maker (Live Worship Version)',
                        prefixIcon: const Icon(Icons.title_rounded),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Live Preview Card
                    if (previewThumbnail != null)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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
                    const SizedBox(height: 18),

                    // Action Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final rawUrl = urlController.text.trim();
                            if (rawUrl.isEmpty) return;

                            final attachment = await YoutubeMetadataService.createAttachmentFromUrl(
                              rawUrl,
                              customTitle: titleController.text.trim().isNotEmpty
                                  ? titleController.text.trim()
                                  : null,
                              addedBy: currentUser?.name ?? 'Team Member',
                            );

                            final updatedSetlist = setlist.copyWith(
                              videoAttachments: [...setlist.videoAttachments, attachment],
                            );

                            await ref.read(setlistRepositoryProvider).saveSetlist(updatedSetlist);
                            ref.read(setlistsRefreshTriggerProvider.notifier).state++;

                            if (context.mounted) {
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Attached "${attachment.title}" to setlist! 🎬'),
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
    final setlistAsync = ref.watch(setlistByIdProvider(widget.setlistId));
    final currentUser = ref.watch(authProvider);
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
        data: (setlist) {
          if (setlist == null) {
            return Center(
              child: Text(
                'Setlist not found',
                style: GoogleFonts.plusJakartaSans(fontSize: 16, color: AppTheme.textSlate),
              ),
            );
          }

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

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Setlist Creation Deadline Alert for Worship Leaders
                if (isWorshipLeader || currentUser?.isMusicDirector == true) ...[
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
                            Text(
                              '${setlist.eventTitle} • $dateStr',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: AppTheme.textSlate,
                                fontWeight: FontWeight.w500,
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

                // Render each category with its songs (Deduplicated Clean Category Name)
                ...setlist.categories.map((category) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 20),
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
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: category.songs.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (context, idx) {
                              final song = category.songs[idx];
                              return ListTile(
                                leading: CircleAvatar(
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
                                title: Text(
                                  song.title,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                                  ),
                                ),
                                subtitle: Text(
                                  '${song.artist} • Key: ${song.originalKey}${song.bpm != null ? " • ${song.bpm} BPM" : ""}',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppTheme.textSlate),
                                ),
                                trailing:
                                    const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Color(0xFF94A3B8)),
                                onTap: () {
                                  context.push('/songs/${song.id}', extra: song);
                                },
                              );
                            },
                          ),
                      ],
                    ),
                  );
                }),
              ],
            ),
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
                    'Reference Audio & Videos',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : AppTheme.textDark,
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

          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: videos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final video = videos[index];
                final thumbnail = video.thumbnailUrl ??
                    (video.videoId != null
                        ? YoutubeMetadataService.getThumbnailUrl(video.videoId!)
                        : 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=300');

                return Material(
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
                        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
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

                          // Title and Subtitle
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
                                Row(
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
                                    const SizedBox(width: 6),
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
                );
              },
            ),
        ],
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
