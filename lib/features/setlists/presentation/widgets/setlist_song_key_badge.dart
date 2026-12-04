import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../../song_library/domain/services/chord_transposer.dart';

/// Displays the effective musical key for a song inside a Setlist.
/// Highlights in violet when transposed for this setlist.
class SetlistSongKeyBadge extends StatelessWidget {
  final Song song;
  final VoidCallback? onTap;

  const SetlistSongKeyBadge({
    super.key,
    required this.song,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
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

    final borderColor = isTransposed
        ? const Color(0xFF7C3AED).withValues(alpha: isDark ? 0.55 : 0.35)
        : Colors.transparent;

    final badge = Container(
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

    if (onTap == null) return badge;

    return Tooltip(
      message: isTransposed
          ? 'Transposed for this setlist (Orig. $originalKey) — tap to adjust'
          : 'Tap to transpose key for this setlist',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: badge,
      ),
    );
  }
}
