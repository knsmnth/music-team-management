import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/responsive/adaptive_modal.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pending_role_access_gate.dart';
import '../../../core/widgets/shimmer_loading.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../notifications/domain/providers/notification_providers.dart';
import '../../notifications/domain/services/schedule_notification_service.dart';
import '../../profile/domain/entities/user_profile.dart';
import '../../service_calendar/data/models/event_model.dart';
import '../../service_calendar/data/repositories/event_repository_impl.dart';
import '../../service_calendar/domain/entities/event.dart';
import '../../song_library/data/repositories/song_repository_impl.dart';
import '../../song_library/domain/entities/song.dart';
import '../../song_library/domain/providers/song_library_providers.dart';
import '../../song_library/domain/services/chord_transposer.dart';
import '../../song_library/domain/services/song_language_helper.dart';
import '../../song_library/domain/services/song_youtube_helper.dart';
import '../../song_library/presentation/pages/song_detail_page.dart';
import '../data/repositories/setlist_repository_impl.dart';
import '../domain/entities/setlist.dart';
import '../domain/providers/setlist_provider.dart';
import '../domain/services/youtube_metadata_service.dart';

class SetlistBuilderScreen extends ConsumerStatefulWidget {
  final String eventId;

  const SetlistBuilderScreen({super.key, required this.eventId});

  @override
  ConsumerState<SetlistBuilderScreen> createState() =>
      _SetlistBuilderScreenState();
}

class _SetlistBuilderScreenState extends ConsumerState<SetlistBuilderScreen> {
  late final TextEditingController _titleController;
  String? _selectedEventId;
  String _selectedEventTitle = '';
  DateTime? _selectedEventDate;
  bool _isSaving = false;
  bool _isTitleUserEdited = false;
  bool _showEventValidationError = false;

  bool get _isEditingExisting =>
      widget.eventId.isNotEmpty && widget.eventId != 'new';

  UserProfile? _safeCurrentUser() {
    try {
      return ref.read(authProvider);
    } catch (_) {
      return null;
    }
  }

  UserProfile? _safeWatchedCurrentUser() {
    try {
      return ref.watch(authProvider);
    } catch (_) {
      return null;
    }
  }

  void _exitBuilder(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else if (GoRouter.maybeOf(context) != null && context.canPop()) {
      context.pop();
    } else if (GoRouter.maybeOf(context) != null) {
      context.go('/dashboard');
    }
  }

  Future<void> _confirmCancel(BuildContext context, Setlist setlist) async {
    final hasDraftChanges = setlist.songCount > 0 ||
        setlist.videoAttachments.isNotEmpty ||
        (_isTitleUserEdited && _titleController.text.trim().isNotEmpty);

    if (!hasDraftChanges) {
      _exitBuilder(context);
      return;
    }

    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor(dialogCtx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.borderColor(dialogCtx)),
        ),
        title: Text(
          'Cancel Setlist?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: AppTheme.primaryTextColor(dialogCtx),
          ),
        ),
        content: Text(
          'Unsaved changes to this setlist will be discarded.',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.secondaryTextColor(dialogCtx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(
              'Keep Editing',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor(dialogCtx),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Discard',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (shouldDiscard == true && context.mounted) {
      _exitBuilder(context);
    }
  }

  Future<void> _confirmClearSetlist(
    BuildContext context,
    String currentKey,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor(dialogCtx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.borderColor(dialogCtx)),
        ),
        title: Text(
          'Clear Setlist?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: AppTheme.primaryTextColor(dialogCtx),
          ),
        ),
        content: Text(
          'Remove all added songs and reference links from this setlist draft?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: AppTheme.secondaryTextColor(dialogCtx),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.dangerColor(dialogCtx),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: const StadiumBorder(),
            ),
            child: Text(
              'Clear All',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      ref
          .read(setlistProvider(currentKey).notifier)
          .clearSetlist(keepEvent: _isEditingExisting);
      setState(() {
        if (!_isEditingExisting) {
          _selectedEventId = null;
          _selectedEventTitle = '';
          _selectedEventDate = null;
          _titleController.clear();
        }
        _isTitleUserEdited = false;
        _showEventValidationError = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.eventId.isNotEmpty && widget.eventId != 'new'
        ? widget.eventId
        : null;
    _titleController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  void _openAddCategoryDialog(BuildContext context, String currentKey) {
    final nameController = TextEditingController();
    String selectedIconKey = '🎵';
    const iconOptions = [
      (key: '🎵', label: 'Music'),
      (key: '⚡', label: 'Praise'),
      (key: '🕊️', label: 'Worship'),
      (key: '📖', label: 'Scripture'),
      (key: '✨', label: 'Special'),
      (key: '🎸', label: 'Band'),
      (key: '🎹', label: 'Keys'),
      (key: '🥁', label: 'Rhythm'),
      (key: '🙌', label: 'Response'),
    ];

    showDialog(
      context: context,
      builder: (context) {
        final isDark = AppTheme.isDarkMode(context);
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor(context),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppTheme.borderColor(context)),
              ),
              title: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(
                        alpha: isDark ? 0.2 : 0.1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.playlist_add_rounded,
                      color: AppTheme.accentColor(context),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Add Song Category',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppTheme.primaryTextColor(context),
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category Name',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryTextColor(context),
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. Offering Song, Opening Hymn',
                        hintStyle: AppTheme.placeholderHintStyle(context),
                        filled: true,
                        fillColor: AppTheme.elevatedSurfaceColor(context),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: AppTheme.borderColor(context)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: AppTheme.borderColor(context)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppTheme.accentColor(context),
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Category Icon',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: iconOptions.map((option) {
                        final isSelected = selectedIconKey == option.key;
                        final style = _CategoryVisualStyle.fromIconKey(
                          option.key,
                          isDark: isDark,
                        );
                        return InkWell(
                          onTap: () =>
                              setDialogState(() => selectedIconKey = option.key),
                          borderRadius: BorderRadius.circular(12),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? style.accentColor.withValues(
                                      alpha: isDark ? 0.28 : 0.16,
                                    )
                                  : AppTheme.elevatedSurfaceColor(context),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? style.accentColor
                                    : AppTheme.borderColor(context),
                                width: isSelected ? 1.8 : 1.0,
                              ),
                            ),
                            child: Tooltip(
                              message: option.label,
                              child: Icon(
                                style.icon,
                                size: 20,
                                color: isSelected
                                    ? style.accentColor
                                    : AppTheme.secondaryTextColor(context),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.secondaryTextColor(context),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final name = nameController.text.trim();
                    if (name.isNotEmpty) {
                      ref
                          .read(setlistProvider(currentKey).notifier)
                          .addCategory(name, icon: selectedIconKey);
                      Navigator.pop(context);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    'Add Category',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _openAddVideoModal(
    BuildContext context,
    String currentKey,
    Setlist setlist,
  ) {
    final urlController = TextEditingController();
    final titleController = TextEditingController();

    // Deduplicate lineup songs while preserving setlist order.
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
        final isDark = AppTheme.isDarkMode(sheetContext);

        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            void checkUrl(String url) async {
              final videoId = YoutubeMetadataService.extractVideoId(url);
              if (videoId != null && videoId.isNotEmpty) {
                setModalState(() {
                  urlValidationError = null;
                  isFetching = true;
                  previewThumbnail =
                      YoutubeMetadataService.getThumbnailUrl(videoId);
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor(modalContext),
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    top: BorderSide(color: AppTheme.borderColor(modalContext)),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 38,
                            height: 4,
                            margin: const EdgeInsets.only(bottom: 14),
                            decoration: BoxDecoration(
                              color: AppTheme.borderColor(modalContext),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.smart_display_rounded,
                                color: Color(0xFFEF4444),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Add Reference Link',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.primaryTextColor(modalContext),
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                color: AppTheme.secondaryTextColor(modalContext),
                              ),
                              onPressed: () => Navigator.pop(sheetContext),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Assign a YouTube recording to a song in your lineup so musicians can open it right from the chords & lyrics.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: AppTheme.secondaryTextColor(modalContext),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Required Song Lineup Assignment
                        Text(
                          'Assign to Song *',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryTextColor(modalContext),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (lineupSongs.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: isDark ? 0.16 : 0.1),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFF59E0B)
                                    .withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: Color(0xFFD97706),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Add at least one song to the Song Lineup first so you can assign this YouTube link to it.',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFFFDE68A)
                                          : const Color(0xFF92400E),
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
                            hint: Text(
                              'Select a song from the lineup...',
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.placeholderHintStyle(modalContext),
                            ),
                            decoration: InputDecoration(
                              prefixIcon: Icon(
                                Icons.music_note_rounded,
                                size: 18,
                                color: AppTheme.accentColor(modalContext),
                              ),
                              errorText: songValidationError,
                              filled: true,
                              fillColor:
                                  AppTheme.elevatedSurfaceColor(modalContext),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppTheme.borderColor(modalContext),
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppTheme.borderColor(modalContext),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: AppTheme.accentColor(modalContext),
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 12,
                              ),
                            ),
                            dropdownColor: AppTheme.surfaceColor(modalContext),
                            items: lineupSongs
                                .map(
                                  (s) => DropdownMenuItem<String>(
                                    value: s.id,
                                    child: Text(
                                      s.artist.trim().isNotEmpty
                                          ? '${s.title} • ${s.artist}'
                                          : s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            AppTheme.primaryTextColor(modalContext),
                                      ),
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

                        Text(
                          'YouTube URL *',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryTextColor(modalContext),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: urlController,
                          autofocus: lineupSongs.isNotEmpty,
                          enabled: lineupSongs.isNotEmpty,
                          onChanged: checkUrl,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: AppTheme.primaryTextColor(modalContext),
                          ),
                          decoration: InputDecoration(
                            hintText: 'https://www.youtube.com/watch?v=...',
                            hintStyle: AppTheme.placeholderHintStyle(modalContext),
                            errorText: urlValidationError,
                            prefixIcon: Icon(
                              Icons.link_rounded,
                              size: 20,
                              color: AppTheme.secondaryTextColor(modalContext),
                            ),
                            filled: true,
                            fillColor: AppTheme.elevatedSurfaceColor(modalContext),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.borderColor(modalContext),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.borderColor(modalContext),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.accentColor(modalContext),
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Video Title (Optional)',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.secondaryTextColor(modalContext),
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: titleController,
                          enabled: lineupSongs.isNotEmpty,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            color: AppTheme.primaryTextColor(modalContext),
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. Way Maker - Live Acoustic',
                            hintStyle: AppTheme.placeholderHintStyle(modalContext),
                            prefixIcon: Icon(
                              Icons.title_rounded,
                              size: 20,
                              color: AppTheme.secondaryTextColor(modalContext),
                            ),
                            filled: true,
                            fillColor: AppTheme.elevatedSurfaceColor(modalContext),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.borderColor(modalContext),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.borderColor(modalContext),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: AppTheme.accentColor(modalContext),
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                        if (previewThumbnail != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.elevatedSurfaceColor(modalContext),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: AppTheme.borderColor(modalContext),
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
                                          child: const Icon(
                                            Icons.movie_rounded,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.play_circle_fill_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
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
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppTheme.primaryTextColor(modalContext),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (lineupSongs.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          InkWell(
                            onTap: () {
                              setModalState(() {
                                saveToLibrary = !saveToLibrary;
                              });
                            },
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
                                      onChanged: (val) {
                                        setModalState(() {
                                          saveToLibrary = val ?? false;
                                        });
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Also save this link to My Song Library',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.primaryTextColor(
                                              modalContext,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          'Unchecked keeps it in this setlist only.',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11,
                                            color: AppTheme.secondaryTextColor(
                                              modalContext,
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
                        const SizedBox(height: 18),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () => Navigator.pop(sheetContext),
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    AppTheme.secondaryTextColor(modalContext),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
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
                                          songValidationError =
                                              'Please assign this link to a song in the lineup';
                                        });
                                        hasError = true;
                                      }
                                      if (rawUrl.isEmpty) {
                                        setModalState(() {
                                          urlValidationError =
                                              'Please enter a YouTube URL';
                                        });
                                        hasError = true;
                                      }
                                      if (hasError) return;

                                      setModalState(() => isSubmitting = true);
                                      final assignedSong = lineupSongs.firstWhere(
                                        (s) => s.id == selectedSongId,
                                      );
                                      final user = _safeCurrentUser();
                                      final customTitle =
                                          titleController.text.trim();

                                      final attachment = customTitle.isNotEmpty
                                          ? YoutubeMetadataService
                                              .createAttachmentSync(
                                              url: rawUrl,
                                              title: customTitle,
                                              songId: assignedSong.id,
                                              songTitle: assignedSong.title,
                                              addedBy: user?.name ?? 'Leader',
                                            )
                                          : await YoutubeMetadataService
                                              .createAttachmentFromUrl(
                                              rawUrl,
                                              songId: assignedSong.id,
                                              songTitle: assignedSong.title,
                                              addedBy: user?.name ?? 'Leader',
                                            );

                                      ref
                                          .read(setlistProvider(currentKey)
                                              .notifier)
                                          .addVideoAttachment(attachment);

                                      if (saveToLibrary) {
                                        try {
                                          final songRepo =
                                              ref.read(songRepositoryProvider);
                                          final allLibSongs =
                                              await songRepo.getAllSongs();
                                          Song? existingLibSong;
                                          for (final candidate in allLibSongs) {
                                            if (candidate.id == assignedSong.id) {
                                              existingLibSong = candidate;
                                              break;
                                            }
                                          }
                                          final baseSong = existingLibSong ??
                                              assignedSong.copyWith(
                                                isLocal: true,
                                              );
                                          final updatedSong =
                                              SongYoutubeHelper.addLink(
                                            baseSong,
                                            SongYoutubeHelper.fromRawUrl(
                                              attachment.url,
                                              title: attachment.title,
                                              fallbackTitle: assignedSong.title,
                                            ),
                                          );
                                          await songRepo
                                              .addSongToLibrary(updatedSong);
                                          ref
                                              .read(libraryRefreshTriggerProvider
                                                  .notifier)
                                              .state++;
                                          ref.invalidate(allSongsProvider);
                                          ref.invalidate(filteredSongsProvider);
                                          ref.invalidate(
                                            songByIdProvider(assignedSong.id),
                                          );
                                        } catch (_) {
                                          // Keep setlist attachment even if library save fails
                                        }
                                      }

                                      if (sheetContext.mounted) {
                                        Navigator.pop(sheetContext);
                                      }
                                    },
                              icon: isSubmitting
                                  ? const SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.add_rounded, size: 17),
                              label: Text(
                                'Add Video',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 10,
                                ),
                                shape: const StadiumBorder(),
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

  void _openSongForSetlistTranspose({
    required BuildContext context,
    required String currentKey,
    required String setlistTitle,
    required String categoryId,
    required int songIndex,
    required Song song,
    required List<SetlistVideoAttachment> setlistVideos,
  }) {
    final matchingVideos =
        setlistVideos.where((v) => v.matchesSong(song)).toList();
    final args = SongDetailRouteArgs(
      song: song,
      setlistTransposeScopeKey:
          'setlist_builder:$currentKey:$categoryId:$songIndex:${song.id}',
      setlistTitle: setlistTitle,
      setlistVideoAttachments: matchingVideos,
      onTransposeChanged: (newOffset) async {
        ref
            .read(setlistProvider(currentKey).notifier)
            .updateSongTransposeOffset(categoryId, songIndex, newOffset);
      },
    );

    // Push directly onto the root Navigator so setlist-scoped callbacks always
    // survive hot reloads without relying on a cached GoRouter route table.
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => SongDetailPage(
          songId: song.id,
          initialSong: args.song,
          setlistTransposeScopeKey: args.setlistTransposeScopeKey,
          setlistTitle: args.setlistTitle,
          onTransposeChanged: args.onTransposeChanged,
          setlistVideoAttachments: args.setlistVideoAttachments,
        ),
      ),
    );
  }

  void _openSongPickerModal(
    BuildContext context,
    String currentKey,
    String categoryId,
    String categoryName,
  ) {
    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 640,
      builder: (context) {
        return _SongPickerModal(
          categoryName: categoryName,
          onSongSelected: (song, youtubeUrl) {
            FocusManager.instance.primaryFocus?.unfocus();
            final librarySongs =
                ref.read(allSongsProvider).value ?? const <Song>[];
            ref
                .read(setlistProvider(currentKey).notifier)
                .addSongToCategory(
                  categoryId,
                  song,
                  youtubeUrl: youtubeUrl,
                  librarySongs: librarySongs,
                );
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Added "${song.title}" to $categoryName'),
                backgroundColor: const Color(0xFF10B981),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveSetlist(
    String currentKey,
    Setlist setlist,
    AsyncValue<List<Event>> eventsAsync,
  ) async {
    final effectiveEventId = _selectedEventId ??
        (_isEditingExisting ? widget.eventId : null) ??
        (setlist.eventId.isNotEmpty && setlist.eventId != 'new'
            ? setlist.eventId
            : null);

    if (effectiveEventId == null || effectiveEventId.isEmpty) {
      setState(() => _showEventValidationError = true);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please select an associated service / event first.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    setState(() {
      _isSaving = true;
      _showEventValidationError = false;
    });
    final user = _safeCurrentUser();

    try {
      final notifier = ref.read(setlistProvider(currentKey).notifier);
      if (_titleController.text.trim().isNotEmpty) {
        notifier.updateTitle(_titleController.text.trim());
      }

      String eventTitle = _selectedEventTitle;
      DateTime? eventDate = _selectedEventDate;

      if (eventTitle.isEmpty &&
          eventsAsync.hasValue &&
          eventsAsync.value != null) {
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

      final saved = await notifier.saveSetlist(
        createdBy: user?.name ?? 'Worship Leader',
      );

      // Notify assigned/role-matched team members when a setlist is added to an event
      if (saved.eventId.isNotEmpty) {
        await ref
            .read(scheduleNotificationServiceProvider)
            .notifySetlistAdded(saved);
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
                    'Saved "${saved.title}" with ${saved.songCount} ${saved.songCount == 1 ? 'song' : 'songs'}',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                    ),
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
            behavior: SnackBarBehavior.floating,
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
    final currentUser = _safeWatchedCurrentUser();
    if (currentUser != null && !currentUser.hasAssignedRole) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            'Setlist Builder',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _exitBuilder(context),
          ),
        ),
        body: const PendingRoleAccessGate(featureTitle: 'Setlist Builder'),
      );
    }

    final effectiveKey = widget.eventId.isNotEmpty
        ? widget.eventId
        : (_selectedEventId ?? 'new_setlist');
    final setlist = ref.watch(setlistProvider(effectiveKey));
    final eventsAsync = ref.watch(eventsStreamProvider);
    final allSetlists = ref.watch(allSetlistsProvider).value ?? const <Setlist>[];
    final librarySongs = ref.watch(allSongsProvider).value ?? const <Song>[];
    final isDark = AppTheme.isDarkMode(context);

    // Live-detect any YouTube links saved on lineup songs (including links
    // added after the song entered the lineup or matched by title+artist in My Library).
    if (setlist.allSongs.isNotEmpty && librarySongs.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref
              .read(setlistProvider(effectiveKey).notifier)
              .syncLibraryYoutubeLinks(librarySongs);
        }
      });
    }

    // Filter events: when creating a new setlist, only show events without a setlist yet.
    // When editing an existing setlist, keep its currently linked event in the dropdown.
    final eventIdsWithSetlist = <String>{};
    for (final existing in allSetlists) {
      if (existing.eventId.isNotEmpty) {
        eventIdsWithSetlist.add(existing.eventId);
        eventIdsWithSetlist.add(EventModel.sanitizeUuid(existing.eventId));
      }
    }

    final linkedEventId = _selectedEventId ??
        (_isEditingExisting ? widget.eventId : null) ??
        (setlist.eventId.isNotEmpty && setlist.eventId != 'new'
            ? setlist.eventId
            : null);
    final linkedEventSanitized =
        linkedEventId != null ? EventModel.sanitizeUuid(linkedEventId) : null;

    final allEvents = eventsAsync.value ?? const <Event>[];
    final availableEvents = allEvents.where((event) {
      final isCurrentLinked = _isEditingExisting &&
          linkedEventId != null &&
          (event.id == linkedEventId ||
              EventModel.sanitizeUuid(event.id) == linkedEventSanitized);
      if (isCurrentLinked) return true;
      final alreadyHasSetlist = eventIdsWithSetlist.contains(event.id) ||
          eventIdsWithSetlist.contains(EventModel.sanitizeUuid(event.id));
      return !alreadyHasSetlist;
    }).toList();

    final hasValidSelectedEvent = linkedEventId != null &&
        linkedEventId.isNotEmpty &&
        (_isEditingExisting ||
            availableEvents.any((e) => e.id == linkedEventId));
    final noAvailableEventsToCreate =
        !_isEditingExisting && !eventsAsync.isLoading && availableEvents.isEmpty;

    // Automatically sync Setlist Title with associated Event title
    final matchingEvent = allEvents
        .where(
          (e) =>
              e.id == _selectedEventId ||
              e.id == widget.eventId ||
              e.id == setlist.eventId,
        )
        .firstOrNull;

    if (!_isTitleUserEdited) {
      if (matchingEvent != null && matchingEvent.title.isNotEmpty) {
        final expectedTitle = '${matchingEvent.title} Song List';
        if (_titleController.text.isEmpty ||
            _titleController.text == 'Sunday Service Song List' ||
            _titleController.text != expectedTitle) {
          _titleController.text = expectedTitle;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              ref
                  .read(setlistProvider(effectiveKey).notifier)
                  .updateTitle(expectedTitle);
            }
          });
        }
      } else if (_titleController.text.isEmpty && setlist.title.isNotEmpty) {
        _titleController.text = setlist.title;
      }
    }

    final totalSongWord = setlist.songCount == 1 ? 'song' : 'songs';
    final hasClearableContent = setlist.songCount > 0 ||
        setlist.videoAttachments.isNotEmpty ||
        _titleController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Setlist Builder',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 19,
            color: AppTheme.primaryTextColor(context),
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Back',
          onPressed: () => _confirmCancel(context, setlist),
        ),
        actions: [
          if (setlist.songCount > 0)
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(
                    alpha: isDark ? 0.2 : 0.1,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${setlist.songCount} $totalSongWord',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentColor(context),
                  ),
                ),
              ),
            ),
          if (hasClearableContent)
            Padding(
              padding: const EdgeInsets.only(right: 8, left: 4),
              child: TextButton.icon(
                onPressed: () => _confirmClearSetlist(context, effectiveKey),
                icon: Icon(
                  Icons.restart_alt_rounded,
                  size: 17,
                  color: AppTheme.dangerColor(context),
                ),
                label: Text(
                  'Clear',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.dangerColor(context),
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: AppTheme.dividerColor(context)),
        ),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final gutter = ResponsiveBreakpoints.gutterForWidth(width);
          final isSplitBuilder = width >= ResponsiveBreakpoints.splitWide;

          final detailsSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _SectionHeader(
                icon: Icons.tune_rounded,
                title: 'SETLIST DETAILS',
              ),
              const SizedBox(height: 10),
              _buildDetailsCard(
                context,
                effectiveKey,
                eventsAsync,
                availableEvents,
                isDark,
              ),
            ],
          );

          final referenceMediaSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SectionHeader(
                      icon: Icons.smart_display_rounded,
                      iconColor: const Color(0xFFEF4444),
                      title: 'REFERENCE MEDIA',
                      badgeText: '${setlist.videoAttachments.length}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ActionPillButton(
                    label: 'Add Link',
                    onPressed: () =>
                        _openAddVideoModal(context, effectiveKey, setlist),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildReferenceVideosCard(context, effectiveKey, setlist, isDark),
            ],
          );

          final lineupSection = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _SectionHeader(
                      icon: Icons.queue_music_rounded,
                      title: 'SONG LINEUP',
                      badgeText: '${setlist.songCount}',
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ActionPillButton(
                    label: 'Add Category',
                    onPressed: () =>
                        _openAddCategoryDialog(context, effectiveKey),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: setlist.categories.length,
                onReorderItem: (oldIdx, newIdx) {
                  ref
                      .read(setlistProvider(effectiveKey).notifier)
                      .reorderCategories(
                        oldIdx,
                        oldIdx < newIdx ? newIdx + 1 : newIdx,
                      );
                },
                itemBuilder: (context, catIndex) {
                  final category = setlist.categories[catIndex];
                  return Container(
                    key: ValueKey('cat_card_${category.id}_$catIndex'),
                    margin: const EdgeInsets.only(bottom: 14.0),
                    child: _DynamicSetlistSection(
                      category: category,
                      categoryIndex: catIndex,
                      totalCategories: setlist.categories.length,
                      onAddSong: () => _openSongPickerModal(
                        context,
                        effectiveKey,
                        category.id,
                        category.cleanName,
                      ),
                      onTapSong: (songIndex, song) =>
                          _openSongForSetlistTranspose(
                        context: context,
                        currentKey: effectiveKey,
                        setlistTitle: setlist.title,
                        categoryId: category.id,
                        songIndex: songIndex,
                        song: song,
                        setlistVideos: setlist.videoAttachments,
                      ),
                      onRemoveSong: (index) {
                        ref
                            .read(setlistProvider(effectiveKey).notifier)
                            .removeSongFromCategory(category.id, index);
                      },
                      onReorder: (oldIdx, newIdx) {
                        ref
                            .read(setlistProvider(effectiveKey).notifier)
                            .reorderSongsInCategory(category.id, oldIdx, newIdx);
                      },
                      onDeleteCategory: () {
                        ref
                            .read(setlistProvider(effectiveKey).notifier)
                            .removeCategory(category.id);
                      },
                    ),
                  );
                },
              ),
            ],
          );

          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(gutter, 16, gutter, 28),
            physics: const BouncingScrollPhysics(),
            child: ResponsiveCenter(
              maxWidth: isSplitBuilder
                  ? ResponsiveBreakpoints.maxCanvasWidth
                  : ResponsiveBreakpoints.maxReadingWidth,
              child: isSplitBuilder
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              detailsSection,
                              const SizedBox(height: 24),
                              referenceMediaSection,
                            ],
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 7,
                          child: lineupSection,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        detailsSection,
                        const SizedBox(height: 24),
                        lineupSection,
                        const SizedBox(height: 12),
                        referenceMediaSection,
                      ],
                    ),
            ),
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          border: Border(
            top: BorderSide(color: AppTheme.dividerColor(context)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: ResponsiveCenter(
            maxWidth: ResponsiveBreakpoints.maxCanvasWidth,
            padding: EdgeInsets.fromLTRB(
              context.responsive.pageGutter,
              12,
              context.responsive.pageGutter,
              12,
            ),
            child: context.isTabletOrLarger
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 46,
                        child: OutlinedButton(
                          onPressed: _isSaving
                              ? null
                              : () => _confirmCancel(context, setlist),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryTextColor(context),
                            side: BorderSide(color: AppTheme.borderColor(context)),
                            backgroundColor: AppTheme.elevatedSurfaceColor(context),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 220,
                        height: 46,
                        child: ElevatedButton.icon(
                          onPressed: _isSaving ||
                                  (noAvailableEventsToCreate &&
                                      !hasValidSelectedEvent)
                              ? null
                              : () =>
                                  _saveSetlist(effectiveKey, setlist, eventsAsync),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_rounded, size: 20),
                          label: Text(
                            _isSaving ? 'Saving Setlist...' : 'Save Setlist',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            disabledBackgroundColor:
                                AppTheme.primaryColor.withValues(alpha: 0.45),
                            disabledForegroundColor:
                                Colors.white.withValues(alpha: 0.85),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: SizedBox(
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _isSaving
                                ? null
                                : () => _confirmCancel(context, setlist),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppTheme.primaryTextColor(context),
                              side: BorderSide(color: AppTheme.borderColor(context)),
                              backgroundColor: AppTheme.elevatedSurfaceColor(context),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton.icon(
                            onPressed: _isSaving ||
                                    (noAvailableEventsToCreate &&
                                        !hasValidSelectedEvent)
                                ? null
                                : () =>
                                    _saveSetlist(effectiveKey, setlist, eventsAsync),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.check_rounded, size: 20),
                            label: Text(
                              _isSaving ? 'Saving Setlist...' : 'Save Setlist',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor:
                                  AppTheme.primaryColor.withValues(alpha: 0.45),
                              disabledForegroundColor:
                                  Colors.white.withValues(alpha: 0.85),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsCard(
    BuildContext context,
    String effectiveKey,
    AsyncValue<List<Event>> eventsAsync,
    List<Event> availableEvents,
    bool isDark,
  ) {
    final canCreateEvent = _safeCurrentUser()?.canCreateEvents == true;
    final selectedValue = _selectedEventId != null &&
            availableEvents.any((e) => e.id == _selectedEventId)
        ? _selectedEventId
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Setlist Title',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.secondaryTextColor(context),
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _titleController,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.primaryTextColor(context),
            ),
            decoration: InputDecoration(
              hintText: 'e.g. Sunday Morning Worship',
              hintStyle: AppTheme.placeholderHintStyle(context),
              prefixIcon: Icon(
                Icons.playlist_play_rounded,
                size: 22,
                color: AppTheme.accentColor(context),
              ),
              filled: true,
              fillColor: AppTheme.elevatedSurfaceColor(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.borderColor(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppTheme.borderColor(context)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: AppTheme.accentColor(context),
                  width: 1.5,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
            onChanged: (val) {
              _isTitleUserEdited = true;
              ref.read(setlistProvider(effectiveKey).notifier).updateTitle(val);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Flexible(
                child: Text(
                  'Associated Service / Event',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '*',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.dangerColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          eventsAsync.when(
            data: (_) {
              if (availableEvents.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.elevatedSurfaceColor(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.warningColor(context)
                          .withValues(alpha: isDark ? 0.45 : 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.event_busy_rounded,
                            size: 18,
                            color: AppTheme.warningColor(context),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'All scheduled events already have a setlist',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primaryTextColor(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Create a new scheduled service event before creating another setlist.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                      ),
                      if (canCreateEvent) ...[
                        const SizedBox(height: 10),
                        _ActionPillButton(
                          label: 'Create Event',
                          onPressed: () {
                            if (GoRouter.maybeOf(context) != null) {
                              context.push('/calendar/new');
                            }
                          },
                        ),
                      ],
                    ],
                  ),
                );
              }

              return DropdownButtonFormField<String>(
                key: ValueKey('event_dropdown_${selectedValue ?? 'none'}'),
                initialValue: selectedValue,
                isExpanded: true,
                dropdownColor: AppTheme.surfaceColor(context),
                borderRadius: BorderRadius.circular(12),
                icon: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 22,
                  color: AppTheme.secondaryTextColor(context),
                ),
                decoration: InputDecoration(
                  hintText: 'Choose a scheduled service...',
                  hintStyle: AppTheme.placeholderHintStyle(context),
                  prefixIcon: Icon(
                    Icons.event_rounded,
                    size: 20,
                    color: AppTheme.accentColor(context),
                  ),
                  filled: true,
                  fillColor: AppTheme.elevatedSurfaceColor(context),
                  errorText: _showEventValidationError && selectedValue == null
                      ? 'Please select a service / event'
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: AppTheme.borderColor(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: AppTheme.borderColor(context)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppTheme.accentColor(context),
                      width: 1.5,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: AppTheme.dangerColor(context),
                      width: 1.2,
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
                items: availableEvents.map((event) {
                  final subtitle =
                      event.location.isNotEmpty ? ' (${event.location})' : '';
                  return DropdownMenuItem<String>(
                    value: event.id,
                    child: Text(
                      '${event.title}$subtitle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryTextColor(context),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    final selected =
                        availableEvents.firstWhere((e) => e.id == val);
                    setState(() {
                      _selectedEventId = selected.id;
                      _selectedEventTitle = selected.title;
                      _selectedEventDate = selected.dateTime;
                      _isTitleUserEdited = false;
                      _showEventValidationError = false;
                      _titleController.text = '${selected.title} Song List';
                    });
                    ref
                        .read(setlistProvider(effectiveKey).notifier)
                        .updateTitle(_titleController.text);
                    ref
                        .read(setlistProvider(effectiveKey).notifier)
                        .updateEvent(
                          selected.id,
                          selected.title,
                          selected.dateTime,
                        );
                  }
                },
              );
            },
            loading: () => const LinearProgressIndicator(minHeight: 2),
            error: (_, __) => Text(
              'Could not load scheduled events.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: AppTheme.dangerColor(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReferenceVideosCard(
    BuildContext context,
    String currentKey,
    Setlist setlist,
    bool isDark,
  ) {
    final videos = setlist.videoAttachments;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      child: videos.isEmpty
          ? Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(
                      alpha: isDark ? 0.16 : 0.08,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.ondemand_video_rounded,
                    size: 19,
                    color: Color(0xFFEF4444),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Attach YouTube recordings so musicians can listen and practice beforehand.',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12.5,
                      color: AppTheme.secondaryTextColor(context),
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: videos.asMap().entries.map((entry) {
                final index = entry.key;
                final video = entry.value;
                final thumbnail = video.thumbnailUrl ??
                    (video.videoId != null
                        ? YoutubeMetadataService.getThumbnailUrl(video.videoId!)
                        : null);
                final assignedSongTitle = video.songTitle?.trim() ?? '';

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == videos.length - 1 ? 0 : 8,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => YoutubeMetadataService.openVideo(video.url),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedSurfaceColor(context),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.borderColor(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            if (thumbnail != null)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Image.network(
                                      thumbnail,
                                      width: 72,
                                      height: 46,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        width: 72,
                                        height: 46,
                                        color: const Color(0xFF1E293B),
                                        child: const Icon(
                                          Icons.movie_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 72,
                                      height: 46,
                                      color:
                                          Colors.black.withValues(alpha: 0.25),
                                    ),
                                    const Icon(
                                      Icons.play_circle_fill_rounded,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    video.title,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppTheme.primaryTextColor(context),
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (assignedSongTitle.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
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
                                            size: 11,
                                            color: AppTheme.accentColor(context),
                                          ),
                                          const SizedBox(width: 3),
                                          Flexible(
                                            child: Text(
                                              assignedSongTitle,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppTheme.accentColor(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove link',
                              icon: Icon(
                                Icons.close_rounded,
                                color: AppTheme.dangerColor(context),
                                size: 19,
                              ),
                              onPressed: () {
                                ref
                                    .read(setlistProvider(currentKey).notifier)
                                    .removeVideoAttachment(video.id);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
    );
  }
}

/// Clean uppercase section label with optional subtle count badge
class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? badgeText;

  const _SectionHeader({
    required this.icon,
    this.iconColor,
    required this.title,
    this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: iconColor ?? AppTheme.accentColor(context),
        ),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: AppTheme.secondaryTextColor(context),
            ),
          ),
        ),
        if (badgeText != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.elevatedSurfaceColor(context)
                  : const Color(0xFFE2E8F0).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              badgeText!,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.secondaryTextColor(context),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Uniform secondary tonal pill button used across all "+ Add ..." actions
class _ActionPillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _ActionPillButton({
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final accent = AppTheme.accentColor(context);

    return Material(
      color: AppTheme.primaryColor.withValues(alpha: isDark ? 0.18 : 0.10),
      shape: StadiumBorder(
        side: BorderSide(
          color: AppTheme.primaryColor.withValues(alpha: isDark ? 0.36 : 0.24),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 16, color: accent),
              const SizedBox(width: 4),
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Visual classification metadata for Song Categories (clean Material vector icons & WCAG AA colors)
class _CategoryVisualStyle {
  final IconData icon;
  final Color accentColor;

  const _CategoryVisualStyle({
    required this.icon,
    required this.accentColor,
  });

  static _CategoryVisualStyle fromCategory(
    SetlistCategory category, {
    required bool isDark,
  }) {
    final lowerName = category.name.toLowerCase();
    if (lowerName.contains('fast') || lowerName.contains('praise')) {
      return _CategoryVisualStyle(
        icon: Icons.bolt_rounded,
        accentColor:
            isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
      );
    }
    if (lowerName.contains('slow') || lowerName.contains('worship')) {
      return _CategoryVisualStyle(
        icon: Icons.spa_rounded,
        accentColor:
            isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
      );
    }
    return fromIconKey(category.icon, isDark: isDark);
  }

  static _CategoryVisualStyle fromIconKey(
    String iconKey, {
    required bool isDark,
  }) {
    switch (iconKey) {
      case '⚡':
        return _CategoryVisualStyle(
          icon: Icons.bolt_rounded,
          accentColor:
              isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
        );
      case '🕊️':
        return _CategoryVisualStyle(
          icon: Icons.spa_rounded,
          accentColor:
              isDark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9),
        );
      case '📖':
        return _CategoryVisualStyle(
          icon: Icons.menu_book_rounded,
          accentColor:
              isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E),
        );
      case '✨':
        return _CategoryVisualStyle(
          icon: Icons.auto_awesome_rounded,
          accentColor:
              isDark ? const Color(0xFFA5B4FC) : const Color(0xFF4338CA),
        );
      case '🎸':
        return _CategoryVisualStyle(
          icon: Icons.queue_music_rounded,
          accentColor:
              isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
        );
      case '🎹':
        return _CategoryVisualStyle(
          icon: Icons.piano_rounded,
          accentColor:
              isDark ? const Color(0xFF22D3EE) : const Color(0xFF0E7490),
        );
      case '🥁':
        return _CategoryVisualStyle(
          icon: Icons.graphic_eq_rounded,
          accentColor:
              isDark ? const Color(0xFFFB923C) : const Color(0xFFC2410C),
        );
      case '🙌':
        return _CategoryVisualStyle(
          icon: Icons.favorite_rounded,
          accentColor:
              isDark ? const Color(0xFFFB7185) : const Color(0xFFBE123C),
        );
      case '🎵':
      default:
        return _CategoryVisualStyle(
          icon: Icons.library_music_rounded,
          accentColor:
              isDark ? const Color(0xFF34D399) : const Color(0xFF047857),
        );
    }
  }
}

class _DynamicSetlistSection extends StatelessWidget {
  final SetlistCategory category;
  final int categoryIndex;
  final int totalCategories;
  final VoidCallback onAddSong;
  final void Function(int songIndex, Song song) onTapSong;
  final ValueChanged<int> onRemoveSong;
  final ReorderCallback onReorder;
  final VoidCallback onDeleteCategory;

  const _DynamicSetlistSection({
    required this.category,
    this.categoryIndex = 0,
    this.totalCategories = 1,
    required this.onAddSong,
    required this.onTapSong,
    required this.onRemoveSong,
    required this.onReorder,
    required this.onDeleteCategory,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final isFast = category.name.toLowerCase().contains('fast');
    final isSlow = category.name.toLowerCase().contains('slow');
    final isCustom = !isFast && !isSlow;

    final style = _CategoryVisualStyle.fromCategory(category, isDark: isDark);
    final count = category.songs.length;
    final countLabel = '$count ${count == 1 ? 'song' : 'songs'}';

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: isDark ? null : AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tinted Category Header
          Container(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            decoration: BoxDecoration(
              color: style.accentColor.withValues(alpha: isDark ? 0.10 : 0.06),
              border: Border(
                bottom: BorderSide(color: AppTheme.dividerColor(context)),
              ),
            ),
            child: Row(
              children: [
                if (totalCategories > 1)
                  ReorderableDragStartListener(
                    index: categoryIndex,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6.0),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: AppTheme.secondaryTextColor(context),
                        size: 20,
                      ),
                    ),
                  ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: style.accentColor.withValues(
                      alpha: isDark ? 0.22 : 0.14,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(style.icon, size: 19, color: style.accentColor),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.cleanName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryTextColor(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        countLabel,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: style.accentColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ActionPillButton(
                  label: 'Add Song',
                  onPressed: onAddSong,
                ),
                if (isCustom) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints:
                        const BoxConstraints(minWidth: 34, minHeight: 34),
                    padding: EdgeInsets.zero,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: AppTheme.dangerColor(context),
                      size: 19,
                    ),
                    onPressed: onDeleteCategory,
                    tooltip: 'Delete Category',
                  ),
                ],
              ],
            ),
          ),

          // Reorderable Song List or Compact Empty Prompt
          if (category.songs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.music_note_outlined,
                    size: 16,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'No songs yet — tap Add Song to build this section.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        color: AppTheme.secondaryTextColor(context),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (int index = 0; index < category.songs.length; index++)
                  Builder(
                    builder: (context) {
                      final song = category.songs[index];
                      final originalKey = song.originalKey.trim();
                      final isTransposed = song.transposeOffset != 0;
                      final effectiveKey = originalKey.isNotEmpty
                          ? ChordTransposer.transposeKey(
                              originalKey,
                              song.transposeOffset,
                            )
                          : '';
                      final canMoveUp = index > 0;
                      final canMoveDown = index < category.songs.length - 1;

                      return Material(
                        key: ValueKey('${category.id}_${song.id}_$index'),
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => onTapSong(index, song),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              border: index < category.songs.length - 1
                                  ? Border(
                                      bottom: BorderSide(
                                        color: AppTheme.dividerColor(context),
                                      ),
                                    )
                                  : null,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: style.accentColor.withValues(
                                      alpha: isDark ? 0.2 : 0.12,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '${index + 1}',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: style.accentColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppTheme.primaryTextColor(
                                            context,
                                          ),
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
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                fontSize: 12,
                                                color:
                                                    AppTheme.secondaryTextColor(
                                                  context,
                                                ),
                                              ),
                                            ),
                                          ),
                                          if (effectiveKey.isNotEmpty) ...[
                                            const SizedBox(width: 8),
                                            _InlineKeyBadge(
                                              keyLabel: effectiveKey,
                                              isTransposed: isTransposed,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (category.songs.length > 1) ...[
                                  IconButton(
                                    tooltip: 'Move song up',
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.keyboard_arrow_up_rounded,
                                      size: 20,
                                      color: canMoveUp
                                          ? AppTheme.secondaryTextColor(context)
                                          : AppTheme.secondaryTextColor(context)
                                              .withValues(alpha: 0.3),
                                    ),
                                    onPressed: canMoveUp
                                        ? () => onReorder(index, index - 1)
                                        : null,
                                  ),
                                  IconButton(
                                    tooltip: 'Move song down',
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(
                                      minWidth: 32,
                                      minHeight: 32,
                                    ),
                                    padding: EdgeInsets.zero,
                                    icon: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 20,
                                      color: canMoveDown
                                          ? AppTheme.secondaryTextColor(context)
                                          : AppTheme.secondaryTextColor(context)
                                              .withValues(alpha: 0.3),
                                    ),
                                    onPressed: canMoveDown
                                        ? () => onReorder(index, index + 2)
                                        : null,
                                  ),
                                ],
                                IconButton(
                                  tooltip: 'Remove song',
                                  visualDensity: VisualDensity.compact,
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  padding: EdgeInsets.zero,
                                  icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    color: AppTheme.dangerColor(context),
                                    size: 20,
                                  ),
                                  onPressed: () => onRemoveSong(index),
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
  }
}

class _InlineKeyBadge extends StatelessWidget {
  final String keyLabel;
  final bool isTransposed;

  const _InlineKeyBadge({
    required this.keyLabel,
    this.isTransposed = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final textColor = isTransposed
        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED))
        : AppTheme.accentColor(context);
    final bgColor = isTransposed
        ? const Color(0xFF7C3AED).withValues(alpha: isDark ? 0.24 : 0.12)
        : AppTheme.primaryColor.withValues(alpha: isDark ? 0.2 : 0.1);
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
        'Key $keyLabel',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: isTransposed ? FontWeight.w800 : FontWeight.w700,
          color: textColor,
        ),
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
  String _selectedLanguage = 'All';

  void _toggleLanguage(String language) {
    final nextLanguage = _selectedLanguage.toLowerCase() == language.toLowerCase()
        ? 'All'
        : language;
    setState(() => _selectedLanguage = nextLanguage);
    if (_isOnline) {
      ref.read(onlineSongsPaginationProvider.notifier).setSearchQuery(
            _searchController.text.trim(),
            language: nextLanguage,
          );
    }
  }

  void _openSongPreview(BuildContext context, Song song) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => SongDetailPage(
          songId: song.id,
          initialSong: song,
          setlistTransposeScopeKey:
              'picker_preview:${widget.categoryName}:${song.id}',
          pickerCategoryName: widget.categoryName,
          onAddToSetlistCategory: (songWithKey) {
            Navigator.of(context, rootNavigator: true).pop();
            widget.onSongSelected(songWithKey, null);
          },
        ),
      ),
    );
  }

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

    return Material(
      color: AppTheme.surfaceColor(context),
      borderRadius: context.isTabletOrLarger
          ? BorderRadius.circular(24)
          : const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        height: adaptiveModalHeight(context, phoneFactor: 0.85, maxDesktopHeight: 680),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.borderColor(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),

            // Modal Header
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Add to ${widget.categoryName}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryTextColor(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.close_rounded,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Source Toggle: "Saved Songs" vs "Search Online" (matching Song Library brand blue style)
            Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: trackBorderColor, width: 1.2),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _PickerSourceTab(
                      label: 'Saved Songs',
                      icon: Icons.library_music_rounded,
                      isActive: !_isOnline,
                      onTap: () => setState(() => _isOnline = false),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: _PickerSourceTab(
                      label: 'Search Online',
                      icon: Icons.public_rounded,
                      isActive: _isOnline,
                      onTap: () {
                        setState(() => _isOnline = true);
                        ref
                            .read(onlineSongsPaginationProvider.notifier)
                            .setSearchQuery(
                              _searchController.text.trim(),
                              language: _selectedLanguage,
                            );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Search Field
            TextField(
              controller: _searchController,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: AppTheme.primaryTextColor(context),
              ),
              decoration: InputDecoration(
                hintText: _isOnline
                    ? 'Search online worship catalog by title/artist...'
                    : 'Search saved library by title or artist...',
                hintStyle: AppTheme.placeholderHintStyle(context),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppTheme.secondaryTextColor(context),
                  size: 20,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          ref.read(searchQueryProvider.notifier).state = '';
                          ref
                              .read(onlineSongsPaginationProvider.notifier)
                              .setSearchQuery(
                                '',
                                language: _selectedLanguage,
                              );
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppTheme.elevatedSurfaceColor(context),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.borderColor(context)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.borderColor(context)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: AppTheme.accentColor(context),
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 11,
                ),
              ),
              onChanged: (val) {
                setState(() {});
                ref.read(searchQueryProvider.notifier).state = val;
                ref
                    .read(onlineSongsPaginationProvider.notifier)
                    .setSearchQuery(val, language: _selectedLanguage);
              },
            ),
            const SizedBox(height: 10),

            // 3-Button Language Filter (Tagalog | Bisaya | English; tap again for all)
            _PickerLanguageToggleRow(
              selectedLanguage: _selectedLanguage,
              onToggle: _toggleLanguage,
            ),
            const SizedBox(height: 10),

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
      data: (rawSongs) {
        final songs = _selectedLanguage == 'All'
            ? rawSongs
            : rawSongs
                .where(
                  (s) =>
                      SongLanguageHelper.matchesLanguage(s, _selectedLanguage),
                )
                .toList();
        if (songs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.music_off_rounded,
                    size: 40,
                    color: AppTheme.secondaryTextColor(context),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _selectedLanguage == 'All'
                        ? 'No saved songs found'
                        : 'No saved $_selectedLanguage songs found',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try searching the online worship catalog instead.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      color: AppTheme.secondaryTextColor(context),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() => _isOnline = true);
                      ref
                          .read(onlineSongsPaginationProvider.notifier)
                          .setSearchQuery(
                            _searchController.text.trim(),
                            language: _selectedLanguage,
                          );
                    },
                    icon: const Icon(Icons.public_rounded, size: 16),
                    label: Text(
                      'Search Online Catalog',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          itemCount: songs.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: AppTheme.dividerColor(context)),
          itemBuilder: (context, index) {
            final song = songs[index];
            return _buildPickerSongTile(context, song, isOnlineResult: false);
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

    if (onlinePagination.errorMessage != null &&
        onlinePagination.songs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: AppTheme.dangerColor(context),
              ),
              const SizedBox(height: 8),
              Text(
                'Could not load online songs',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () =>
                    ref.read(onlineSongsPaginationProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  'Try Again',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: const StadiumBorder(),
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
              Icon(
                Icons.search_off_rounded,
                size: 40,
                color: AppTheme.secondaryTextColor(context),
              ),
              const SizedBox(height: 8),
              Text(
                'No online songs found',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppTheme.primaryTextColor(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Try searching for another title, artist, or keyword.',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: _onlineScrollController,
      physics: const BouncingScrollPhysics(),
      itemCount: onlinePagination.songs.length +
          (onlinePagination.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) =>
          Divider(height: 1, color: AppTheme.dividerColor(context)),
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
        return _buildPickerSongTile(context, song, isOnlineResult: true);
      },
    );
  }

  Widget _buildPickerSongTile(
    BuildContext context,
    Song song, {
    required bool isOnlineResult,
  }) {
    final keyText = song.originalKey.trim();

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: isOnlineResult
          ? Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.public_rounded,
                size: 17,
                color: AppTheme.accentColor(context),
              ),
            )
          : null,
      title: Text(
        song.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          fontSize: 14,
          color: AppTheme.primaryTextColor(context),
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Row(
          children: [
            Flexible(
              child: Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ),
            if (keyText.isNotEmpty) ...[
              const SizedBox(width: 8),
              _InlineKeyBadge(keyLabel: keyText),
            ],
          ],
        ),
      ),
      trailing: ElevatedButton(
        onPressed: () => widget.onSongSelected(song, null),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          minimumSize: const Size(0, 34),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: const StadiumBorder(),
        ),
        child: Text(
          'Add',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      onTap: () => _openSongPreview(context, song),
    );
  }
}

class _PickerLanguageToggleRow extends StatelessWidget {
  final String selectedLanguage;
  final ValueChanged<String> onToggle;

  const _PickerLanguageToggleRow({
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

    return Row(
      children: [
        for (int i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Builder(
              builder: (context) {
                final opt = options[i];
                final isSelected = selectedLanguage.toLowerCase() ==
                    opt.value.toLowerCase();
                return Material(
                  color: isSelected
                      ? opt.activeBg
                      : AppTheme.elevatedSurfaceColor(context),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected
                          ? opt.activeBg
                          : AppTheme.borderColor(context),
                      width: isSelected ? 1.6 : 1.0,
                    ),
                  ),
                  child: InkWell(
                    onTap: () => onToggle(opt.value),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSelected)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 15,
                                color: Colors.white,
                              )
                            else
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: opt.dotColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                opt.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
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
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _PickerSourceTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _PickerSourceTab({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final inactiveColor =
        isDark ? const Color(0xFFCBD5E1) : const Color(0xFF1E3A8A);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryColor : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(
                    alpha: isDark ? 0.34 : 0.24,
                  ),
                  blurRadius: 6,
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
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isActive ? Colors.white : inactiveColor,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight:
                            isActive ? FontWeight.w800 : FontWeight.w700,
                        fontSize: 13.5,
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
    );
  }
}
