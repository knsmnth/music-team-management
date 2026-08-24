import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/services/chord_transposer.dart';

class ChordProView extends StatelessWidget {
  final String content;
  final String originalKey;
  final int transposeOffset;
  final double fontSize;
  final bool showChords;

  const ChordProView({
    super.key,
    required this.content,
    this.originalKey = 'C',
    this.transposeOffset = 0,
    this.fontSize = 15.0,
    this.showChords = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. If content lacks chord brackets, auto-generate harmonic worship chords based on originalKey
    final contentWithChords = ChordTransposer.hasChords(content)
        ? content
        : ChordTransposer.autoGenerateChordPro(content, defaultKey: originalKey);

    // 2. Transpose the ChordPro content if offset is non-zero
    final processedContent = transposeOffset != 0
        ? ChordTransposer.transposeContent(contentWithChords, transposeOffset)
        : contentWithChords;

    final lines = ChordTransposer.parseChordPro(processedContent);

    if (lines.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'No lyrics or chords available for this song.',
            style: GoogleFonts.plusJakartaSans(
              color: isDark ? AppTheme.textSlate : const Color(0xFF64748B),
              fontSize: 14,
            ),
          ),
        ),
      );
    }

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines.map((line) => _buildLine(context, line, isDark)).toList(),
      ),
    );
  }

  Widget _buildLine(BuildContext context, ChordProLine line, bool isDark) {
    // Hide title/artist/key directives that are already in header
    if (line.isDirective &&
        (line.directiveName == 'title' ||
            line.directiveName == 'artist' ||
            line.directiveName == 'key')) {
      return const SizedBox.shrink();
    }

    // Section Header (e.g. [Verse 1], [Chorus], [Bridge])
    if (line.isHeader) {
      final headerText = line.directiveValue ?? line.segments.first.text;
      return Container(
        margin: const EdgeInsets.only(top: 20, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isDark
              ? AppTheme.primaryColor.withValues(alpha: 0.15)
              : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isDark
                ? AppTheme.primaryColor.withValues(alpha: 0.3)
                : const Color(0xFFBFDBFE),
            width: 1,
          ),
        ),
        child: Text(
          headerText.toUpperCase(),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.8,
            color: isDark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8),
          ),
        ),
      );
    }

    // Empty line spacing
    if (line.isEmpty) {
      return const SizedBox(height: 14);
    }

    // Check if line has any chords
    final hasChordsInLine = showChords && line.segments.any((s) => s.hasChord);

    if (!hasChordsInLine) {
      // Plain lyric line
      final fullText = line.segments.map((s) => s.text).join();
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 3.0),
        child: Text(
          fullText,
          style: GoogleFonts.robotoMono(
            fontSize: fontSize,
            height: 1.5,
            color: isDark ? AppTheme.textLight : const Color(0xFF1E293B),
          ),
        ),
      );
    }

    // Line with chords stacked above lyrics
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        children: line.segments.map((segment) {
          return _buildSegment(segment, isDark);
        }).toList(),
      ),
    );
  }

  Widget _buildSegment(ChordSegment segment, bool isDark) {
    final chordColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final lyricColor = isDark ? AppTheme.textLight : const Color(0xFF0F172A);

    return IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Chord label
          if (showChords)
            Container(
              height: 20,
              alignment: Alignment.bottomLeft,
              child: segment.hasChord
                  ? Text(
                      segment.chord!,
                      style: GoogleFonts.robotoMono(
                        fontSize: fontSize - 1,
                        fontWeight: FontWeight.w700,
                        color: chordColor,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          // Lyric text
          Text(
            segment.text.isEmpty && segment.hasChord ? '  ' : segment.text,
            style: GoogleFonts.robotoMono(
              fontSize: fontSize,
              height: 1.2,
              color: lyricColor,
            ),
          ),
        ],
      ),
    );
  }
}
