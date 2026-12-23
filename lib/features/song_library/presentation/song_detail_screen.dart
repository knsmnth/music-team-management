import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/responsive/adaptive_modal.dart';
import '../../../core/responsive/responsive_breakpoints.dart';
import '../../../core/responsive/responsive_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/domain/providers/auth_provider.dart';
import '../../setlists/domain/entities/setlist.dart';
import '../../setlists/domain/services/youtube_metadata_service.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/providers/transposer_provider.dart';
import '../domain/services/chord_transposer.dart';
import '../domain/services/song_youtube_helper.dart';
import 'pages/add_edit_song_page.dart';
import 'widgets/chord_pro_view.dart';

/// Represents a single song slot inside a Setlist for stage Previous / Next navigation.
class SetlistSongQueueEntry {
  final String categoryId;
  final String categoryName;
  final int songIndex;
  final Song song;
  final Future<void> Function(int newOffset)? onTransposeChanged;
  final List<SetlistVideoAttachment>? videoAttachments;

  const SetlistSongQueueEntry({
    required this.categoryId,
    required this.categoryName,
    required this.songIndex,
    required this.song,
    this.onTransposeChanged,
    this.videoAttachments,
  });
}

/// Optional route arguments when opening [SongDetailScreen] from a specific Setlist.
/// Keeps transposition isolated to that setlist and notifies it immediately on change.
class SongDetailRouteArgs {
  final Song song;
  final String? setlistTransposeScopeKey;
  final String? setlistTitle;
  final Future<void> Function(int newOffset)? onTransposeChanged;
  final List<SetlistSongQueueEntry>? setlistQueue;
  final int initialQueueIndex;
  final String? pickerCategoryName;
  final void Function(Song songWithKey)? onAddToSetlistCategory;
  final List<SetlistVideoAttachment>? setlistVideoAttachments;

  const SongDetailRouteArgs({
    required this.song,
    this.setlistTransposeScopeKey,
    this.setlistTitle,
    this.onTransposeChanged,
    this.setlistQueue,
    this.initialQueueIndex = 0,
    this.pickerCategoryName,
    this.onAddToSetlistCategory,
    this.setlistVideoAttachments,
  });
}

class SongDetailScreen extends ConsumerStatefulWidget {
  final String songId;
  final Song? initialSong;
  final String? setlistTransposeScopeKey;
  final String? setlistTitle;
  final Future<void> Function(int newOffset)? onTransposeChanged;
  final List<SetlistSongQueueEntry>? setlistQueue;
  final int initialQueueIndex;
  final String? pickerCategoryName;
  final void Function(Song songWithKey)? onAddToSetlistCategory;
  final List<SetlistVideoAttachment>? setlistVideoAttachments;

  const SongDetailScreen({
    super.key,
    required this.songId,
    this.initialSong,
    this.setlistTransposeScopeKey,
    this.setlistTitle,
    this.onTransposeChanged,
    this.setlistQueue,
    this.initialQueueIndex = 0,
    this.pickerCategoryName,
    this.onAddToSetlistCategory,
    this.setlistVideoAttachments,
  });

  @override
  ConsumerState<SongDetailScreen> createState() => _SongDetailScreenState();
}

class _SongDetailScreenState extends ConsumerState<SongDetailScreen> {
  final ScrollController _scrollController = ScrollController();
  late int _setlistOffset;
  late int _currentQueueIndex;
  final Map<int, int> _queueOffsets = {};
  final Map<String, Song> _localSongOverrides = {};

  bool get _hasQueue =>
      widget.setlistQueue != null && widget.setlistQueue!.isNotEmpty;

  bool get _isPickerPreview => widget.onAddToSetlistCategory != null;

  bool get _isSetlistScoped =>
      _hasQueue ||
      _isPickerPreview ||
      widget.setlistTransposeScopeKey != null ||
      widget.onTransposeChanged != null;

  SetlistSongQueueEntry? get _activeQueueEntry =>
      _hasQueue ? widget.setlistQueue![_currentQueueIndex] : null;

  int get _activeSetlistOffset =>
      _hasQueue ? (_queueOffsets[_currentQueueIndex] ?? 0) : _setlistOffset;

  @override
  void initState() {
    super.initState();
    if (_hasQueue) {
      final queue = widget.setlistQueue!;
      _currentQueueIndex = widget.initialQueueIndex.clamp(0, queue.length - 1);
      for (int i = 0; i < queue.length; i++) {
        _queueOffsets[i] = queue[i].song.transposeOffset.clamp(-11, 11);
      }
      _setlistOffset = _queueOffsets[_currentQueueIndex] ?? 0;
    } else {
      _currentQueueIndex = 0;
      _setlistOffset = (widget.initialSong?.transposeOffset ?? 0).clamp(-11, 11);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _updateSetlistOffset(int nextOffset) {
    final clamped = nextOffset.clamp(-11, 11);
    setState(() {
      if (_hasQueue) {
        _queueOffsets[_currentQueueIndex] = clamped;
      }
      _setlistOffset = clamped;
    });
    if (_hasQueue) {
      _activeQueueEntry?.onTransposeChanged?.call(clamped);
    } else {
      widget.onTransposeChanged?.call(clamped);
    }
  }

  void _stepQueue(int delta) {
    if (!_hasQueue) return;
    final nextIndex = _currentQueueIndex + delta;
    if (nextIndex < 0 || nextIndex >= widget.setlistQueue!.length) return;
    setState(() {
      _currentQueueIndex = nextIndex;
      _setlistOffset = _queueOffsets[nextIndex] ?? 0;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _popScreen(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else if (GoRouter.maybeOf(context) != null && context.canPop()) {
      context.pop();
    }
  }

  Future<void> _confirmDeleteSong(BuildContext context, WidgetRef ref, Song song) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF141C2F) : Colors.white,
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
        context.pop();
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
    final activeSongBase = _activeQueueEntry?.song ?? widget.initialSong;
    final activeSongId = activeSongBase?.id ?? widget.songId;
    final songAsync = ref.watch(songByIdProvider(activeSongId));
    final allLibrarySongs = ref.watch(allSongsProvider).value ?? const <Song>[];
    final matchedLibrarySong = songAsync.value ??
        (activeSongBase != null
            ? SongYoutubeHelper.findLibraryMatch(activeSongBase, allLibrarySongs)
            : null);
    final librarySong = _localSongOverrides[activeSongId] ?? matchedLibrarySong;
    final song = _isSetlistScoped && activeSongBase != null
        ? (activeSongBase.content.trim().isEmpty && librarySong != null
            ? activeSongBase.copyWith(content: librarySong.content)
            : activeSongBase)
        : (librarySong ?? activeSongBase);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (song == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Song Details'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final transposeOffset = _isSetlistScoped
        ? _activeSetlistOffset
        : ref.watch(songTransposeOffsetProvider(song.id));
    final currentUser = ref.watch(authProvider);
    final canManageSongs = currentUser?.canAddSongs ?? false;
    final isSavedAsync = ref.watch(isSongSavedProvider(song));
    final isSavedInLibrary = song.isLocal || (isSavedAsync.value ?? false);
    final canManageYoutubeLinks =
        canManageSongs && !_isSetlistScoped && isSavedInLibrary;
    final youtubeLinks = _resolveDisplayYoutubeLinks(song, librarySong);

    final currentKey = ChordTransposer.transposeKey(song.originalKey, transposeOffset);

    void handleTransposeDown() {
      if (_isSetlistScoped) {
        final next = (_activeSetlistOffset - 1) < -11
            ? 11
            : _activeSetlistOffset - 1;
        _updateSetlistOffset(next);
      } else {
        ref.read(songTransposeOffsetProvider(song.id).notifier).transposeDown();
      }
    }

    void handleTransposeUp() {
      if (_isSetlistScoped) {
        final next = (_activeSetlistOffset + 1) > 11
            ? -11
            : _activeSetlistOffset + 1;
        _updateSetlistOffset(next);
      } else {
        ref.read(songTransposeOffsetProvider(song.id).notifier).transposeUp();
      }
    }

    void handleReset() {
      if (_isSetlistScoped) {
        _updateSetlistOffset(0);
      } else {
        ref.read(songTransposeOffsetProvider(song.id).notifier).reset();
      }
    }

    void handleEditSong() {
      if (GoRouter.maybeOf(context) != null) {
        context.push('/songs/${song.id}/edit', extra: song);
      } else {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AddEditSongPage(existingSong: song),
          ),
        );
      }
    }

    Future<void> handleSaveToLibrary() async {
      final repository = ref.read(songRepositoryProvider);
      final songToSave = song.copyWith(
        transposeOffset: _isSetlistScoped ? 0 : transposeOffset,
        isLocal: true,
      );
      await repository.addSongToLibrary(songToSave);
      ref.read(libraryRefreshTriggerProvider.notifier).state++;

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Saved "${song.title}" to your Song Library!',
                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isStageSplit = width >= ResponsiveBreakpoints.splitMedium;
            final gutter = ResponsiveBreakpoints.gutterForWidth(width);
            final sidePanelWidth = (width * 0.34).clamp(310.0, 380.0);

            final songInfoWidget = _SongInfoSection(
              song: song,
              currentKey: currentKey,
              transposeOffset: transposeOffset,
              isSetlistScoped: _isSetlistScoped,
            );

            final transposerWidget = _TransposerWidget(
              song: song,
              currentKey: currentKey,
              transposeOffset: transposeOffset,
              isSetlistScoped: _isSetlistScoped,
              onTransposeDown: handleTransposeDown,
              onTransposeUp: handleTransposeUp,
              onReset: handleReset,
            );

            final youtubeCardWidget =
                (canManageYoutubeLinks || youtubeLinks.isNotEmpty)
                    ? _buildYoutubeLinksCard(
                        context: context,
                        isDark: isDark,
                        song: song,
                        links: youtubeLinks,
                        canManage: canManageYoutubeLinks,
                      )
                    : null;

            final chordSheetHeader = Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Lyrics & Chords (ChordPro)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: isStageSplit ? 17 : 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                if (transposeOffset != 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${transposeOffset > 0 ? "+$transposeOffset" : transposeOffset} semitones',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ],
            );

            final readOnlyBanner = !isSavedInLibrary
                ? Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: Color(0xFF3B82F6),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Online Preview (Read-Only). Save this song to edit chords & sync with setlists.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isDark
                                  ? const Color(0xFF93C5FD)
                                  : const Color(0xFF1D4ED8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : null;

            final chordSheetCard = Container(
              width: double.infinity,
              padding: EdgeInsets.all(isStageSplit ? 24 : 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
                ),
              ),
              child: ChordProView(
                content: song.content,
                originalKey: song.originalKey,
                transposeOffset: transposeOffset,
                fontSize: isStageSplit ? 16.5 : 15,
                autoGenerateChords: !song.isLocal,
              ),
            );

            final bottomBar = _isPickerPreview
                ? _PickerPreviewBottomBar(
                    categoryName: widget.pickerCategoryName ?? 'Setlist',
                    currentKey: currentKey,
                    isTransposed: transposeOffset != 0,
                    onAddToCategory: () {
                      final baseWithKey =
                          song.copyWith(transposeOffset: transposeOffset);
                      final mergedSong = youtubeLinks.isNotEmpty
                          ? SongYoutubeHelper.withLinks(
                              baseWithKey,
                              youtubeLinks,
                            )
                          : baseWithKey;
                      widget.onAddToSetlistCategory!(mergedSong);
                    },
                  )
                : _isSetlistScoped
                    ? _SetlistStageBottomBar(
                        hasQueue: _hasQueue,
                        currentIndex: _currentQueueIndex,
                        totalCount: widget.setlistQueue?.length ?? 1,
                        isSavedInLibrary: isSavedInLibrary,
                        onPrevious: _hasQueue && _currentQueueIndex > 0
                            ? () => _stepQueue(-1)
                            : null,
                        onNext: _hasQueue &&
                                _currentQueueIndex <
                                    widget.setlistQueue!.length - 1
                            ? () => _stepQueue(1)
                            : null,
                        onDone: () => _popScreen(context),
                        onSaveToLibrary: canManageSongs ? handleSaveToLibrary : null,
                      )
                    : _BottomActionBar(
                        isSaved: isSavedInLibrary,
                        canManageSongs: canManageSongs,
                        onAddToLibrary: handleSaveToLibrary,
                        onDeleteFromLibrary: () =>
                            _confirmDeleteSong(context, ref, song),
                      );

            return Stack(
              children: [
                if (isStageSplit)
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: ResponsiveCenter(
                      maxWidth: 1320,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left Sticky Stage Control Panel
                          SizedBox(
                            width: sidePanelWidth,
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(gutter, 16, 12, 128),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  songInfoWidget,
                                  const SizedBox(height: 16),
                                  transposerWidget,
                                  if (youtubeCardWidget != null) ...[
                                    const SizedBox(height: 16),
                                    youtubeCardWidget,
                                  ],
                                  if (_hasQueue) ...[
                                    const SizedBox(height: 16),
                                    _buildDesktopQueuePanel(context, isDark),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: AppTheme.dividerColor(context),
                          ),
                          // Right Spacious ChordPro Stage Canvas
                          Expanded(
                            child: SingleChildScrollView(
                              controller: _scrollController,
                              physics: const BouncingScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(24, 16, gutter, 132),
                              child: ResponsiveCenter(
                                maxWidth: 820,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    chordSheetHeader,
                                    const SizedBox(height: 12),
                                    if (readOnlyBanner != null) readOnlyBanner,
                                    chordSheetCard,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  SingleChildScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 132),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 76),
                          ResponsiveCenter(
                            maxWidth: 760,
                            padding: EdgeInsets.symmetric(horizontal: gutter),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                songInfoWidget,
                                const SizedBox(height: 16),
                                transposerWidget,
                                if (youtubeCardWidget != null) ...[
                                  const SizedBox(height: 16),
                                  youtubeCardWidget,
                                ],
                                const SizedBox(height: 20),
                                chordSheetHeader,
                                const SizedBox(height: 12),
                                if (readOnlyBanner != null) readOnlyBanner,
                                chordSheetCard,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Top Header Bar with Back & modern Edit action
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: _SongDetailHeader(
                    title: song.title,
                    subtitle: _activeQueueEntry?.categoryName,
                    onBack: () => _popScreen(context),
                    onEdit: (canManageSongs && isSavedInLibrary)
                        ? handleEditSong
                        : null,
                  ),
                ),

                // Context-Aware Bottom Action Bar
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: isStageSplit
                      ? Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 680),
                            child: bottomBar,
                          ),
                        )
                      : bottomBar,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDesktopQueuePanel(BuildContext context, bool isDark) {
    final queue = widget.setlistQueue!;
    final accent = AppTheme.accentColor(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(context, borderRadius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.queue_music_rounded, size: 18, color: accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.setlistTitle?.isNotEmpty == true
                      ? widget.setlistTitle!
                      : 'Setlist Queue',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryTextColor(context),
                  ),
                ),
              ),
              Text(
                '${_currentQueueIndex + 1}/${queue.length}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.secondaryTextColor(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < queue.length; i++) ...[
            Builder(
              builder: (context) {
                final entry = queue[i];
                final isActive = i == _currentQueueIndex;
                final entryOffset = _queueOffsets[i] ?? entry.song.transposeOffset;
                final entryKey = ChordTransposer.transposeKey(
                  entry.song.originalKey,
                  entryOffset,
                );
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () {
                      setState(() {
                        _currentQueueIndex = i;
                        _setlistOffset = _queueOffsets[i] ?? 0;
                      });
                      if (_scrollController.hasClients) {
                        _scrollController.jumpTo(0);
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.primaryColor.withValues(
                                alpha: isDark ? 0.22 : 0.10,
                              )
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: isActive
                            ? Border.all(
                                color: accent.withValues(alpha: 0.45),
                              )
                            : null,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            child: Text(
                              '${i + 1}.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isActive
                                    ? accent
                                    : AppTheme.secondaryTextColor(context),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.song.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12.5,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isActive
                                        ? accent
                                        : AppTheme.primaryTextColor(context),
                                  ),
                                ),
                                Text(
                                  entry.categoryName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10.5,
                                    color: AppTheme.secondaryTextColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.elevatedSurfaceColor(context),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              entryKey,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  List<SongYoutubeLink> _resolveDisplayYoutubeLinks(Song song, Song? librarySong) {
    final results = <SongYoutubeLink>[];
    final seen = <String>{};

    void addIfNew(SongYoutubeLink link) {
      if (link.url.trim().isEmpty) return;
      if (seen.add(link.dedupeKey)) {
        results.add(link);
      }
    }

    if (_isSetlistScoped) {
      final scopedAttachments =
          _activeQueueEntry?.videoAttachments ?? widget.setlistVideoAttachments ?? const [];
      for (final att in scopedAttachments) {
        if (!att.matchesSong(song)) continue;
        addIfNew(
          SongYoutubeHelper.fromRawUrl(
            att.url,
            title: att.title,
            fallbackTitle: song.title,
          ),
        );
      }
    }

    for (final link in SongYoutubeHelper.extractLinks(song)) {
      addIfNew(link);
    }

    if (_isSetlistScoped && librarySong != null) {
      for (final link in SongYoutubeHelper.extractLinks(librarySong)) {
        addIfNew(link);
      }
    }

    return results;
  }

  Future<void> _removeLibraryYoutubeLink(Song song, SongYoutubeLink link) async {
    final updatedSong = SongYoutubeHelper.removeLink(song, link);
    setState(() {
      _localSongOverrides[song.id] = updatedSong;
    });
    final repo = ref.read(songRepositoryProvider);
    await repo.addSongToLibrary(updatedSong);
    ref.read(libraryRefreshTriggerProvider.notifier).state++;
    ref.invalidate(songByIdProvider(song.id));
    ref.invalidate(allSongsProvider);
    ref.invalidate(filteredSongsProvider);
  }

  void _openAddLibraryYoutubeLinkModal(Song song) {
    final urlController = TextEditingController();
    final titleController = TextEditingController();
    bool isSaving = false;
    String? errorText;
    String? previewVideoId;

    showAdaptiveModalSheet(
      context: context,
      maxDialogWidth: 520,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (modalContext, setModalState) {
            final isDark = Theme.of(modalContext).brightness == Brightness.dark;
            final bottomInset = MediaQuery.of(modalContext).viewInsets.bottom;

            return Container(
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomInset + 20),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF141C2F) : Colors.white,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.white24 : Colors.black12,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.ondemand_video_rounded,
                            color: Color(0xFFEF4444),
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Add YouTube Link',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppTheme.textLight : AppTheme.textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: urlController,
                      autofocus: true,
                      onChanged: (val) {
                        setModalState(() {
                          errorText = null;
                          previewVideoId = SongYoutubeHelper.extractVideoId(val);
                        });
                      },
                      decoration: InputDecoration(
                        labelText: 'YouTube URL *',
                        hintText: 'https://youtu.be/... or youtube.com/watch?v=...',
                        hintStyle: AppTheme.placeholderHintStyle(context),
                        prefixIcon: const Icon(Icons.link_rounded, size: 18),
                        errorText: errorText,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    if (previewVideoId != null) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Image.network(
                            YoutubeMetadataService.getThumbnailUrl(previewVideoId!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFF0F172A),
                              alignment: Alignment.center,
                              child: const Icon(
                                Icons.ondemand_video_rounded,
                                color: Color(0xFFEF4444),
                                size: 32,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleController,
                      decoration: InputDecoration(
                        labelText: 'Title (Optional)',
                        hintText: 'e.g. Official Live, Key of G Guide',
                        hintStyle: AppTheme.placeholderHintStyle(context),
                        prefixIcon: const Icon(Icons.title_rounded, size: 18),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: isSaving ? null : () => Navigator.pop(sheetContext),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isSaving
                                ? null
                                : () async {
                                    final rawUrl = urlController.text.trim();
                                    if (rawUrl.isEmpty) {
                                      setModalState(() => errorText = 'Please enter a YouTube URL');
                                      return;
                                    }
                                    final videoId = SongYoutubeHelper.extractVideoId(rawUrl);
                                    final parsedUri = Uri.tryParse(rawUrl);
                                    if (videoId == null &&
                                        (parsedUri == null || !parsedUri.hasScheme)) {
                                      setModalState(
                                        () => errorText = 'Please enter a valid YouTube link',
                                      );
                                      return;
                                    }

                                    setModalState(() => isSaving = true);
                                    final customTitle = titleController.text.trim();
                                    final fallbackTitle = song.title.isNotEmpty
                                        ? song.title
                                        : 'YouTube Reference';
                                    final resolvedTitle = customTitle.isNotEmpty
                                        ? customTitle
                                        : await YoutubeMetadataService.fetchVideoTitle(
                                            rawUrl,
                                            defaultTitle: fallbackTitle,
                                          );

                                    final newLink = SongYoutubeHelper.fromRawUrl(
                                      rawUrl,
                                      title: resolvedTitle,
                                      fallbackTitle: fallbackTitle,
                                    );
                                    final updatedSong = SongYoutubeHelper.addLink(song, newLink);

                                    final repo = ref.read(songRepositoryProvider);
                                    await repo.addSongToLibrary(updatedSong);
                                    ref.read(libraryRefreshTriggerProvider.notifier).state++;
                                    ref.invalidate(songByIdProvider(song.id));
                                    ref.invalidate(allSongsProvider);
                                    ref.invalidate(filteredSongsProvider);

                                    if (!mounted) return;
                                    setState(() {
                                      _localSongOverrides[song.id] = updatedSong;
                                    });
                                    if (sheetContext.mounted) {
                                      Navigator.pop(sheetContext);
                                    }
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Saved YouTube link to "${song.title}"',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        backgroundColor: const Color(0xFF10B981),
                                        behavior: SnackBarBehavior.floating,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: isSaving
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Save Link',
                                    style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                                  ),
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

  Widget _buildYoutubeLinksCard({
    required BuildContext context,
    required bool isDark,
    required Song song,
    required List<SongYoutubeLink> links,
    required bool canManage,
  }) {
    final borderColor = isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0);
    final surfaceColor = isDark ? const Color(0xFF141C2F) : const Color(0xFFF8FAFC);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.ondemand_video_rounded,
                size: 18,
                color: Color(0xFFEF4444),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Reference YouTube Links',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                    if (links.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${links.length}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (canManage) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _openAddLibraryYoutubeLinkModal(song),
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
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
                        const SizedBox(width: 3),
                        Text(
                          'Add Link',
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
          if (links.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Add YouTube links to this song — they will auto-appear in Setlist Builder.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            Column(
              children: links.asMap().entries.map((entry) {
                final idx = entry.key;
                final link = entry.value;
                return Padding(
                  padding: EdgeInsets.only(bottom: idx == links.length - 1 ? 0 : 8),
                  child: InkWell(
                    onTap: () => YoutubeMetadataService.openVideo(link.url),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0B1120) : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: borderColor),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: SizedBox(
                              width: 60,
                              height: 38,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (link.thumbnailUrl != null)
                                    Image.network(
                                      link.thumbnailUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Container(
                                        color: const Color(0xFF0F172A),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Color(0xFFEF4444),
                                          size: 20,
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      color: const Color(0xFF0F172A),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        color: Color(0xFFEF4444),
                                        size: 20,
                                      ),
                                    ),
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.55),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  link.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Tap to open on YouTube',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    color: const Color(0xFFEF4444),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (canManage)
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: Color(0xFF64748B),
                              ),
                              tooltip: 'Remove YouTube link',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              onPressed: () => _removeLibraryYoutubeLink(song, link),
                            )
                          else
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                Icons.open_in_new_rounded,
                                size: 16,
                                color: Color(0xFF64748B),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

/// 1. Glassmorphic Header Component (Back + Title + Modern Edit Icon; no duplicate delete)
class _SongDetailHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final VoidCallback onBack;
  final VoidCallback? onEdit;

  const _SongDetailHeader({
    required this.title,
    this.subtitle,
    required this.onBack,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.92),
            border: Border(
              bottom: BorderSide(
                color: AppTheme.dividerColor(context),
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.primaryTextColor(context),
                  size: 24,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryTextColor(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondaryTextColor(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (onEdit != null) ...[
                const SizedBox(width: 8),
                Tooltip(
                  message: 'Edit Song',
                  child: Material(
                    color: AppTheme.primaryColor.withValues(
                      alpha: isDark ? 0.2 : 0.1,
                    ),
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: onEdit,
                      child: SizedBox(
                        width: 38,
                        height: 38,
                        child: Icon(
                          Icons.edit_rounded,
                          color: AppTheme.accentColor(context),
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 2. Song Info Section with Title, Artist, Genre & BPM
class _SongInfoSection extends StatelessWidget {
  final Song song;
  final String currentKey;
  final int transposeOffset;
  final bool isSetlistScoped;

  const _SongInfoSection({
    required this.song,
    required this.currentKey,
    required this.transposeOffset,
    this.isSetlistScoped = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          song.title,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          song.artist,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (isSetlistScoped && transposeOffset != 0)
              _MetaPill(
                label: 'Setlist Key: $currentKey',
                color: const Color(0xFF7C3AED),
              ),
            _MetaPill(
              label: 'Original Key: ${song.originalKey}',
              color: AppTheme.primaryColor,
            ),
            if (song.genre != null && song.genre!.isNotEmpty)
              _MetaPill(
                label: song.genre!,
                color: const Color(0xFF8B5CF6),
              ),
            if (song.bpm != null)
              _MetaPill(
                label: '${song.bpm} BPM',
                color: const Color(0xFFF59E0B),
              ),
            _MetaPill(
              label: '${song.timeSignature} Time',
              color: const Color(0xFF10B981),
            ),
            if (song.ccliNumber != null && song.ccliNumber!.isNotEmpty)
              _MetaPill(
                label: 'CCLI #${song.ccliNumber}',
                color: const Color(0xFF64748B),
              ),
          ],
        ),
      ],
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaPill({
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.4 : 0.25),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isDark ? color.withValues(alpha: 0.9) : color,
        ),
      ),
    );
  }
}

/// 3. Transposer Control Widget
class _TransposerWidget extends StatelessWidget {
  final Song song;
  final String currentKey;
  final int transposeOffset;
  final bool isSetlistScoped;
  final VoidCallback onTransposeDown;
  final VoidCallback onTransposeUp;
  final VoidCallback onReset;

  const _TransposerWidget({
    required this.song,
    required this.currentKey,
    required this.transposeOffset,
    required this.isSetlistScoped,
    required this.onTransposeDown,
    required this.onTransposeUp,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final prefix = isSetlistScoped ? 'Setlist Key • ' : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141C2F) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF23304A) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Key details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Key Transposer',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  transposeOffset == 0
                      ? '${prefix}Original: ${song.originalKey}'
                      : '${prefix}Shift: ${transposeOffset > 0 ? "+$transposeOffset" : transposeOffset} semitone(s)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: isSetlistScoped && transposeOffset != 0
                        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED))
                        : const Color(0xFF64748B),
                    fontWeight: isSetlistScoped && transposeOffset != 0
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Right: - [Key] + controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TransposerSquareButton(
                icon: Icons.remove_rounded,
                onTap: onTransposeDown,
                isDark: isDark,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 50),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  currentKey,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isSetlistScoped && transposeOffset != 0
                        ? (isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED))
                        : AppTheme.primaryColor,
                  ),
                ),
              ),
              _TransposerSquareButton(
                icon: Icons.add_rounded,
                onTap: onTransposeUp,
                isDark: isDark,
              ),
              if (transposeOffset != 0) ...[
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  tooltip: 'Reset Key',
                  onPressed: onReset,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TransposerSquareButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isDark;

  const _TransposerSquareButton({
    required this.icon,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B1120) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
        ),
      ),
    );
  }
}

/// 4. Sticky Bottom Action Bar with "Add to Song Library" & "Remove from Library"
class _BottomActionBar extends StatelessWidget {
  final bool isSaved;
  final bool canManageSongs;
  final VoidCallback onAddToLibrary;
  final VoidCallback onDeleteFromLibrary;

  const _BottomActionBar({
    required this.isSaved,
    required this.canManageSongs,
    required this.onAddToLibrary,
    required this.onDeleteFromLibrary,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(
                color: isDark
                    ? const Color(0xFF23304A)
                    : const Color(0xFFE2E8F0),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: isSaved
                    ? Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 48,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: const Color(0xFF10B981).withValues(alpha: 0.4),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: Color(0xFF10B981),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'In Your Song Library',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: const Color(0xFF10B981),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (canManageSongs) ...[
                            const SizedBox(width: 10),
                            IconButton(
                              onPressed: onDeleteFromLibrary,
                              tooltip: 'Remove from Library',
                              style: IconButton.styleFrom(
                                backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                                  ),
                                ),
                                minimumSize: const Size(48, 48),
                              ),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFEF4444),
                                size: 22,
                              ),
                            ),
                          ],
                        ],
                      )
                    : (canManageSongs
                        ? ElevatedButton.icon(
                            onPressed: onAddToLibrary,
                            icon: const Icon(Icons.bookmark_add_rounded, size: 20),
                            label: Text(
                              'Add to Song Library',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.primaryColor,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 2,
                            ),
                          )
                        : const SizedBox.shrink()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 5. Setlist Stage Bottom Navigation Bar (Previous / Position / Next + optional Save to Library)
class _SetlistStageBottomBar extends StatelessWidget {
  final bool hasQueue;
  final int currentIndex;
  final int totalCount;
  final bool isSavedInLibrary;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onDone;
  final VoidCallback? onSaveToLibrary;

  const _SetlistStageBottomBar({
    required this.hasQueue,
    required this.currentIndex,
    required this.totalCount,
    required this.isSavedInLibrary,
    required this.onPrevious,
    required this.onNext,
    required this.onDone,
    required this.onSaveToLibrary,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(color: AppTheme.dividerColor(context)),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isSavedInLibrary && onSaveToLibrary != null) ...[
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: onSaveToLibrary,
                    icon: Icon(
                      Icons.bookmark_add_outlined,
                      size: 16,
                      color: AppTheme.accentColor(context),
                    ),
                    label: Text(
                      'Save to My Song Library',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.accentColor(context),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor.withValues(
                        alpha: isDark ? 0.14 : 0.06,
                      ),
                      side: BorderSide(
                        color: AppTheme.primaryColor.withValues(
                          alpha: isDark ? 0.35 : 0.25,
                        ),
                      ),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (hasQueue)
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onPrevious,
                        icon: const Icon(Icons.chevron_left_rounded, size: 20),
                        label: Text(
                          'Previous',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: onPrevious != null
                              ? AppTheme.primaryTextColor(context)
                              : AppTheme.secondaryTextColor(context)
                                  .withValues(alpha: 0.45),
                          side: BorderSide(color: AppTheme.borderColor(context)),
                          backgroundColor: AppTheme.elevatedSurfaceColor(context),
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(
                            alpha: isDark ? 0.2 : 0.1,
                          ),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${currentIndex + 1} / $totalCount',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.accentColor(context),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: onNext,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppTheme.elevatedSurfaceColor(context),
                          disabledForegroundColor:
                              AppTheme.secondaryTextColor(context)
                                  .withValues(alpha: 0.45),
                          elevation: 0,
                          minimumSize: const Size(0, 46),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Next',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.chevron_right_rounded, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: onDone,
                    icon: const Icon(Icons.check_rounded, size: 19),
                    label: Text(
                      'Done',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 6. Picker Preview Bottom Bar when inspecting a song before adding to a Setlist category
class _PickerPreviewBottomBar extends StatelessWidget {
  final String categoryName;
  final String currentKey;
  final bool isTransposed;
  final VoidCallback onAddToCategory;

  const _PickerPreviewBottomBar({
    required this.categoryName,
    required this.currentKey,
    required this.isTransposed,
    required this.onAddToCategory,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDarkMode(context);
    final label = isTransposed
        ? 'Add to $categoryName (Key $currentKey)'
        : 'Add to $categoryName';

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: isDark
                ? const Color(0xFF0F172A).withValues(alpha: 0.95)
                : Colors.white.withValues(alpha: 0.95),
            border: Border(
              top: BorderSide(color: AppTheme.dividerColor(context)),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onAddToCategory,
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
