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

  /// When `true`, plain lyrics with no chords will have harmonic chords
  /// auto-generated from [originalKey] (used for fetched online songs).
  final bool autoGenerateChords;

  const ChordProView({
    super.key,
    required this.content,
    this.originalKey = 'C',
    this.transposeOffset = 0,
    this.fontSize = 15.0,
    this.showChords = true,
    this.autoGenerateChords = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 1. Normalize pasted chords-over-lyrics / parenthesized chords if present,
    //    or auto-generate harmonic chords only when explicitly enabled.
    String normalizedContent;
    if (ChordTransposer.hasChords(content)) {
      normalizedContent = content;
    } else if (ChordTransposer.hasInlineOrOverLyricChords(content)) {
      normalizedContent = ChordTransposer.convertPastedToChordPro(content);
    } else if (autoGenerateChords) {
      normalizedContent = ChordTransposer.autoGenerateChordPro(
        content,
        defaultKey: originalKey,
      );
    } else {
      normalizedContent = content;
    }

    // 2. Transpose the ChordPro content if offset is non-zero
    final processedContent = transposeOffset != 0
        ? ChordTransposer.transposeContent(normalizedContent, transposeOffset)
        : normalizedContent;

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
    // Hide metadata directives that are already displayed in header/badges
    if (line.isDirective &&
        (line.directiveName == 'title' ||
            line.directiveName == 'artist' ||
            line.directiveName == 'key' ||
            line.directiveName == 'language' ||
            line.directiveName == 'youtube')) {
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
          style: TextStyle(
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
          style: TextStyle(
            fontSize: fontSize,
            height: 1.5,
            color: isDark ? AppTheme.textLight : const Color(0xFF1E293B),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final fitsSingleRow = maxWidth.isInfinite ||
            _estimateLineWidth(context, line.segments) <= maxWidth - 2;

        final pieces = fitsSingleRow
            ? line.segments.map((s) => [s]).toList()
            : _buildWordClusters(line.segments);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.end,
            runSpacing: 4,
            children: pieces.map((cluster) {
              if (cluster.length == 1) {
                return _buildSegmentPiece(cluster.first, isDark);
              }
              return Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: cluster
                    .map((piece) => _buildSegmentPiece(piece, isDark))
                    .toList(),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  double _estimateLineWidth(BuildContext context, List<ChordSegment> segments) {
    final textScaler = MediaQuery.textScalerOf(context);
    var totalWidth = 0.0;

    for (final segment in segments) {
      final lyricWidth = _measureTextWidth(
        segment.text.isEmpty && segment.hasChord ? ' ' : segment.text,
        TextStyle(fontSize: fontSize, height: 1.25),
        textScaler,
      );
      final chordWidth = (showChords && segment.hasChord)
          ? _measureTextWidth(
              segment.chord!,
              TextStyle(fontSize: fontSize - 1, fontWeight: FontWeight.w700),
              textScaler,
            )
          : 0.0;
      final extraPadding = (segment.text.isEmpty && segment.hasChord) ? 12.0 : 0.0;
      totalWidth += (lyricWidth > chordWidth ? lyricWidth : chordWidth) + extraPadding;
    }

    return totalWidth;
  }

  static double _measureTextWidth(
    String text,
    TextStyle style,
    TextScaler textScaler,
  ) {
    if (text.isEmpty) return 0.0;
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    return painter.width;
  }

  /// Splits [segments] on word boundaries while keeping contiguous non-whitespace
  /// pieces (such as mid-word chords `amaz[G]ing`) together in one cluster.
  static List<List<ChordSegment>> _buildWordClusters(List<ChordSegment> segments) {
    final clusters = <List<ChordSegment>>[];
    var currentCluster = <ChordSegment>[];
    final tokenRegex = RegExp(r'\S+\s*|\s+');

    void flushCluster() {
      if (currentCluster.isNotEmpty) {
        clusters.add(currentCluster);
        currentCluster = <ChordSegment>[];
      }
    }

    for (final segment in segments) {
      if (segment.text.isEmpty) {
        if (segment.hasChord) {
          currentCluster.add(segment);
          // Standalone chord without attached word can wrap after itself.
          flushCluster();
        }
        continue;
      }

      final matches = tokenRegex.allMatches(segment.text).toList();
      for (var i = 0; i < matches.length; i++) {
        final tokenText = matches[i].group(0)!;
        final pieceChord = i == 0 ? segment.chord : null;

        // If a chord precedes leading whitespace, flush any previous open word
        // first so the space+chord stays attached to the following text or wraps cleanly.
        if (tokenText.trim().isEmpty) {
          if (currentCluster.isNotEmpty && pieceChord == null) {
            currentCluster.add(ChordSegment(text: tokenText));
            flushCluster();
          } else {
            flushCluster();
            currentCluster.add(ChordSegment(chord: pieceChord, text: tokenText));
            flushCluster();
          }
          continue;
        }

        currentCluster.add(ChordSegment(chord: pieceChord, text: tokenText));
        if (RegExp(r'\s$').hasMatch(tokenText)) {
          flushCluster();
        }
      }
    }

    flushCluster();
    return clusters;
  }

  Widget _buildSegmentPiece(ChordSegment segment, bool isDark) {
    final chordColor = isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    final lyricColor = isDark ? AppTheme.textLight : const Color(0xFF0F172A);
    final isChordOnly = segment.text.isEmpty && segment.hasChord;

    return Padding(
      padding: isChordOnly
          ? const EdgeInsets.only(right: 12)
          : EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showChords)
            SizedBox(
              height: fontSize + 6,
              child: segment.hasChord
                  ? Align(
                      alignment: Alignment.bottomLeft,
                      widthFactor: 1.0,
                      child: Text(
                        segment.chord!,
                        style: TextStyle(
                          fontSize: fontSize - 1,
                          fontWeight: FontWeight.w700,
                          color: chordColor,
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          Text(
            isChordOnly ? ' ' : segment.text,
            style: TextStyle(
              fontSize: fontSize,
              height: 1.25,
              color: lyricColor,
            ),
          ),
        ],
      ),
    );
  }
}
