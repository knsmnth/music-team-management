import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/app_theme.dart';
import '../data/repositories/song_repository_impl.dart';
import '../domain/entities/song.dart';
import '../domain/providers/song_library_providers.dart';
import '../domain/providers/transposer_provider.dart';
import '../domain/services/chord_transposer.dart';
import 'widgets/chord_pro_view.dart';

class SongDetailScreen extends ConsumerWidget {
  final String songId;
  final Song? initialSong;

  const SongDetailScreen({
    super.key,
    required this.songId,
    this.initialSong,
  });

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
  Widget build(BuildContext context, WidgetRef ref) {
    final songAsync = ref.watch(songByIdProvider(songId));
    final song = songAsync.value ?? initialSong;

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

    final transposeOffset = ref.watch(songTransposeOffsetProvider(song.id));
    final isSavedAsync = ref.watch(isSongSavedProvider(song));
    final isSavedInLibrary = song.isLocal || (isSavedAsync.value ?? false);

    final currentKey = ChordTransposer.transposeKey(song.originalKey, transposeOffset);

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 76),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 1. Song Metadata Header
                          _SongInfoSection(
                            song: song,
                            currentKey: currentKey,
                            transposeOffset: transposeOffset,
                          ),
                          const SizedBox(height: 16),

                          // 2. Transposer Bar (Interactive Reactive Widget)
                          _TransposerWidget(
                            song: song,
                            currentKey: currentKey,
                            transposeOffset: transposeOffset,
                          ),
                          const SizedBox(height: 24),

                          // 3. Lyrics & Chords Section Title
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Lyrics & Chords (ChordPro)',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppTheme.textLight : const Color(0xFF0F172A),
                                ),
                              ),
                              if (transposeOffset != 0)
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
                          ),
                          const SizedBox(height: 12),

                          // Read-Only / Editable indicator
                          if (!isSavedInLibrary)
                            Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFF3B82F6).withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.info_outline_rounded, color: Color(0xFF3B82F6), size: 18),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Online Preview (Read-Only). Save this song to edit chords & sync with setlists.',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          // 4. ChordPro Interactive Viewer
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: ChordProView(
                              content: song.content,
                              originalKey: song.originalKey,
                              transposeOffset: transposeOffset,
                              fontSize: 15,
                              autoGenerateChords: !song.isLocal,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Top Header Bar with Back, Edit, and optional Delete action
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _SongDetailHeader(
                title: song.title,
                onEdit: isSavedInLibrary
                    ? () {
                        context.push('/songs/${song.id}/edit', extra: song);
                      }
                    : null,
                onDelete: isSavedInLibrary ? () => _confirmDeleteSong(context, ref, song) : null,
              ),
            ),

            // Bottom Sticky Action Bar: "Add to Song Library" or "In Library / Remove"
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _BottomActionBar(
                isSaved: isSavedInLibrary,
                onAddToLibrary: () async {
                  final repository = ref.read(songRepositoryProvider);
                  // Save with current transpose offset if applied
                  final songToSave = song.copyWith(
                    transposeOffset: transposeOffset,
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
                },
                onDeleteFromLibrary: () => _confirmDeleteSong(context, ref, song),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 1. Glassmorphic Header Component
class _SongDetailHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _SongDetailHeader({
    required this.title,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 8),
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
                onPressed: () => context.pop(),
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  size: 24,
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onEdit != null)
                IconButton(
                  onPressed: onEdit,
                  tooltip: 'Edit Song',
                  icon: Icon(
                    Icons.edit_note_rounded,
                    color: isDark ? AppTheme.textLight : AppTheme.textDark,
                    size: 24,
                  ),
                ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  tooltip: 'Remove from Library',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFEF4444),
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

/// 2. Song Info Section with Title, Artist, Genre & BPM
class _SongInfoSection extends StatelessWidget {
  final Song song;
  final String currentKey;
  final int transposeOffset;

  const _SongInfoSection({
    required this.song,
    required this.currentKey,
    required this.transposeOffset,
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
class _TransposerWidget extends ConsumerWidget {
  final Song song;
  final String currentKey;
  final int transposeOffset;

  const _TransposerWidget({
    required this.song,
    required this.currentKey,
    required this.transposeOffset,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final notifier = ref.read(songTransposeOffsetProvider(song.id).notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Left: Key details
          Column(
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
                    ? 'Original: ${song.originalKey}'
                    : 'Shift: ${transposeOffset > 0 ? "+$transposeOffset" : transposeOffset} semitone(s)',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          // Right: - [Key] + controls
          Row(
            children: [
              _TransposerSquareButton(
                icon: Icons.remove_rounded,
                onTap: () => notifier.transposeDown(),
                isDark: isDark,
              ),
              Container(
                constraints: const BoxConstraints(minWidth: 54),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  currentKey,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              _TransposerSquareButton(
                icon: Icons.add_rounded,
                onTap: () => notifier.transposeUp(),
                isDark: isDark,
              ),
              if (transposeOffset != 0) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  tooltip: 'Reset Key',
                  onPressed: () => notifier.reset(),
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
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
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
  final VoidCallback onAddToLibrary;
  final VoidCallback onDeleteFromLibrary;

  const _BottomActionBar({
    required this.isSaved,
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
                    ? const Color(0xFF334155)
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
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: Color(0xFF10B981),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'In Your Song Library',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
                      )
                    : ElevatedButton.icon(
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
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
