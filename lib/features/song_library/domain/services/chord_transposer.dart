class ChordSegment {
  final String? chord;
  final String text;

  const ChordSegment({this.chord, required this.text});

  bool get hasChord => chord != null && chord!.trim().isNotEmpty;
}

class ChordProLine {
  final List<ChordSegment> segments;
  final bool isDirective;
  final String? directiveName;
  final String? directiveValue;
  final bool isHeader;

  const ChordProLine({
    required this.segments,
    this.isDirective = false,
    this.directiveName,
    this.directiveValue,
    this.isHeader = false,
  });

  bool get isEmpty =>
      segments.isEmpty ||
      (segments.length == 1 && !segments.first.hasChord && segments.first.text.trim().isEmpty);
}

class ChordTransposer {
  static const List<String> sharpNotes = [
    'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B'
  ];

  static const List<String> flatNotes = [
    'C', 'Db', 'D', 'Eb', 'E', 'F', 'Gb', 'G', 'Ab', 'A', 'Bb', 'B'
  ];

  static final Map<String, int> noteToSemitone = {
    'C': 0, 'B#': 0,
    'C#': 1, 'DB': 1, 'Db': 1,
    'D': 2,
    'D#': 3, 'EB': 3, 'Eb': 3,
    'E': 4, 'FB': 4, 'Fb': 4,
    'F': 5, 'E#': 5,
    'F#': 6, 'GB': 6, 'Gb': 6,
    'G': 7,
    'G#': 8, 'AB': 8, 'Ab': 8,
    'A': 9,
    'A#': 10, 'BB': 10, 'Bb': 10,
    'B': 11, 'CB': 11, 'Cb': 11,
  };

  static final RegExp _sectionKeywordPattern = RegExp(
    r'^(Verse(?:\s*\d+)?|Pre-?Chorus(?:\s*\d+)?|Chorus(?:\s*\d+)?|Bridge(?:\s*\d+)?|Intro(?:\s*\d+)?|Outro(?:\s*\d+)?|Tag(?:\s*\d+)?|Interlude(?:\s*\d+)?|Instrumental|Turnaround|Ending|Vamp|Refrain|V\d+|C\d+|B\d+)$',
    caseSensitive: false,
  );

  static final RegExp _bracketSectionHeaderRegex = RegExp(
    r'^\[(Verse(?:\s*\d+)?|Pre-?Chorus(?:\s*\d+)?|Chorus(?:\s*\d+)?|Bridge(?:\s*\d+)?|Intro(?:\s*\d+)?|Outro(?:\s*\d+)?|Tag(?:\s*\d+)?|Interlude(?:\s*\d+)?|Instrumental|Turnaround|Ending|Vamp|Refrain|V\d+|C\d+|B\d+)\]$',
    caseSensitive: false,
  );

  static final RegExp _plainSectionHeaderRegex = RegExp(
    r'^(Verse(?:\s*\d+)?|Pre-?Chorus(?:\s*\d+)?|Chorus(?:\s*\d+)?|Bridge(?:\s*\d+)?|Intro(?:\s*\d+)?|Outro(?:\s*\d+)?|Tag(?:\s*\d+)?|Interlude(?:\s*\d+)?|Instrumental|Turnaround|Ending|Vamp|Refrain)\s*[:\-]?$',
    caseSensitive: false,
  );

  static final RegExp _sectionPrefixWithChordsRegex = RegExp(
    r'^(Verse(?:\s*\d+)?|Pre-?Chorus(?:\s*\d+)?|Chorus(?:\s*\d+)?|Bridge(?:\s*\d+)?|Intro(?:\s*\d+)?|Outro(?:\s*\d+)?|Tag(?:\s*\d+)?|Interlude(?:\s*\d+)?|Instrumental|Turnaround|Ending|Vamp|Refrain)\s*:\s+(.+)$',
    caseSensitive: false,
  );

  static final RegExp _chordTokenRegex = RegExp(
    r'^[A-G](?:#|b|♯|♭)?'
    r'(?:(?:maj|min|m|M|aug|dim|sus|add|alt|dom)?\d*'
    r'(?:maj|min|m|M|aug|dim|sus|add|alt|dom|\+|°|ø)?\d*'
    r'(?:(?:#|b|♯|♭)?(?:5|6|7|9|11|13))?'
    r'(?:\([^)]+\))?)'
    r'(?:/[A-G](?:#|b|♯|♭)?)?$',
  );

  static final RegExp _chordLineFillerRegex = RegExp(
    r'^(?:\|+|/+|-+|–+|—+|\*+|~+|\(?(?:x\d+|\d+x)\)?|N\.?C\.?)$',
    caseSensitive: false,
  );

  /// Validates whether [rawToken] is a musical chord name (e.g. `G`, `D/F#`, `F#m7`, `Bbsus4`).
  ///
  /// Uses case-sensitive root note matching (`[A-G]`) so lowercase lyric words
  /// like `am`, `a`, or `in` are never misidentified as chords.
  static bool isValidChordToken(String rawToken) {
    final cleaned = rawToken.trim().replaceAll(RegExp(r'^[\[\(]+|[\]\),.;:]+$'), '');
    if (cleaned.isEmpty) return false;
    return _chordTokenRegex.hasMatch(cleaned);
  }

  /// Returns `true` when [line] consists solely of musical chords (and optional
  /// bar separators like `|`, `/`, `-`, `(2x)`).
  static bool isChordLine(String line, {bool allowAmbiguousSingleA = false}) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) return false;
    if (_bracketSectionHeaderRegex.hasMatch(trimmed) ||
        _plainSectionHeaderRegex.hasMatch(trimmed)) {
      return false;
    }
    if (RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]').hasMatch(trimmed)) {
      return false;
    }

    // Split on whitespace and bar characters while keeping bar tokens separate.
    final rawTokens = trimmed
        .replaceAll('|', ' | ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    if (rawTokens.isEmpty) return false;

    final chordTokens = <String>[];
    for (final token in rawTokens) {
      if (_chordLineFillerRegex.hasMatch(token)) {
        continue;
      }
      if (!isValidChordToken(token)) {
        return false;
      }
      chordTokens.add(token);
    }

    if (chordTokens.isEmpty) return false;

    // Avoid treating a standalone English article "A" as a chord line unless
    // accompanied by spacing/bar lines or broader chord-chart context.
    if (!allowAmbiguousSingleA &&
        chordTokens.length == 1 &&
        chordTokens.first == 'A' &&
        !trimmed.contains('|') &&
        line == trimmed) {
      return false;
    }

    return true;
  }

  /// Check if the content has any valid `[Chord]` brackets.
  static bool hasChords(String content) {
    final regex = RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]');
    final lines = content.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('{') || _bracketSectionHeaderRegex.hasMatch(trimmed)) {
        continue;
      }
      if (regex.hasMatch(trimmed)) return true;
    }
    return false;
  }

  /// Returns `true` if [content] contains ChordPro `[Chord]` brackets,
  /// chords-over-lyrics lines, or parenthesized inline chords like `(G)Amazing`.
  static bool hasInlineOrOverLyricChords(String content) {
    if (hasChords(content)) return true;

    final normalized = content.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');

    for (final line in lines) {
      if (isChordLine(line)) return true;
      final prefixMatch = _sectionPrefixWithChordsRegex.firstMatch(line.trim());
      if (prefixMatch != null && isChordLine(prefixMatch.group(2)!)) {
        return true;
      }
      if (_hasParenthesizedChord(line)) return true;
    }

    return false;
  }

  static bool _hasParenthesizedChord(String line) {
    final parenRegex = RegExp(r'\(([^)\s]+)\)');
    for (final match in parenRegex.allMatches(line)) {
      final candidate = match.group(1) ?? '';
      if (candidate != 'A' && isValidChordToken(candidate)) {
        return true;
      }
    }
    return false;
  }

  /// Detects pasted chords-over-lyrics charts, parenthesized inline chords, and
  /// unbracketed section headers, converting them cleanly to ChordPro markup.
  ///
  /// Plain lyrics without chords and already-valid ChordPro markup are preserved.
  static String convertPastedToChordPro(String rawText) {
    if (rawText.isEmpty) return rawText;

    final normalized = rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll('\t', '    ');

    final lines = normalized.split('\n');
    final hasChartContext = hasChords(normalized) ||
        lines.any((l) => isChordLine(l)) ||
        lines.any((l) => _hasParenthesizedChord(l)) ||
        lines.any((l) {
          final m = _sectionPrefixWithChordsRegex.firstMatch(l.trim());
          return m != null && isChordLine(m.group(2)!);
        });

    final out = <String>[];

    for (var i = 0; i < lines.length; i++) {
      final rawLine = lines[i];
      final trimmed = rawLine.trim();

      if (trimmed.isEmpty) {
        out.add('');
        continue;
      }

      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        out.add(trimmed);
        continue;
      }

      if (_bracketSectionHeaderRegex.hasMatch(trimmed)) {
        out.add(trimmed);
        continue;
      }

      // Section header prefix + chords on same line (e.g. "Intro: C  G  Am  F")
      final prefixMatch = _sectionPrefixWithChordsRegex.firstMatch(trimmed);
      if (prefixMatch != null &&
          isChordLine(prefixMatch.group(2)!, allowAmbiguousSingleA: hasChartContext)) {
        final headerLabel = _formatSectionHeader(prefixMatch.group(1)!);
        out.add('[$headerLabel]');
        out.add(_formatStandaloneChordLine(prefixMatch.group(2)!));
        continue;
      }

      // Plain section header (e.g. "Verse 1:", "CHORUS", "Bridge:")
      final plainHeaderMatch = _plainSectionHeaderRegex.firstMatch(trimmed);
      if (plainHeaderMatch != null && hasChartContext) {
        final headerLabel = _formatSectionHeader(plainHeaderMatch.group(1)!);
        out.add('[$headerLabel]');
        continue;
      }

      // Line already uses [Chord] inline syntax
      if (RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]').hasMatch(trimmed)) {
        out.add(rawLine);
        continue;
      }

      // Chords-over-lyrics or standalone chord line
      if (isChordLine(rawLine, allowAmbiguousSingleA: hasChartContext)) {
        final nextLine = (i + 1 < lines.length) ? lines[i + 1] : null;
        if (nextLine != null && _isMergeableLyricLine(nextLine, hasChartContext)) {
          out.add(_mergeChordAndLyricLines(rawLine, nextLine));
          i++; // Consumed the paired lyric line
        } else {
          out.add(_formatStandaloneChordLine(rawLine));
        }
        continue;
      }

      // Normal lyric line: convert any parenthesized chords like (G)Amazing
      out.add(_convertParenthesizedChords(rawLine));
    }

    return out.join('\n');
  }

  static bool _isMergeableLyricLine(String line, bool hasChartContext) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) return false;
    if (_bracketSectionHeaderRegex.hasMatch(trimmed)) return false;
    if (_plainSectionHeaderRegex.hasMatch(trimmed)) return false;
    if (RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]').hasMatch(trimmed)) return false;
    if (isChordLine(line, allowAmbiguousSingleA: hasChartContext)) return false;
    return true;
  }

  static String _formatSectionHeader(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;
    return trimmed
        .split(RegExp(r'\s+'))
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1).toLowerCase()}')
        .join(' ');
  }

  static String _formatStandaloneChordLine(String chordLine) {
    final tokens = chordLine
        .trim()
        .replaceAll('|', ' | ')
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();

    final formatted = <String>[];
    for (final token in tokens) {
      if (isValidChordToken(token)) {
        final cleaned = token.replaceAll(RegExp(r'^[\[\(]+|[\]\),.;:]+$'), '');
        formatted.add('[$cleaned]');
      } else {
        formatted.add(token);
      }
    }
    return formatted.join('   ');
  }

  static String _mergeChordAndLyricLines(String chordLine, String lyricLine) {
    final tokenMatches = RegExp(r'\S+').allMatches(chordLine);
    final chordPositions = <({int column, String chord})>[];

    for (final match in tokenMatches) {
      final token = match.group(0)!;
      if (_chordLineFillerRegex.hasMatch(token) || !isValidChordToken(token)) {
        continue;
      }
      final cleaned = token.replaceAll(RegExp(r'^[\[\(]+|[\]\),.;:]+$'), '');
      chordPositions.add((column: match.start, chord: cleaned));
    }

    if (chordPositions.isEmpty) return lyricLine;

    final buffer = StringBuffer();
    var cursor = 0;

    for (final item in chordPositions) {
      var targetCol = item.column;

      if (targetCol < lyricLine.length) {
        // If chord column landed on the space immediately before a word, snap to
        // the start of that word so `[G]steady` renders cleanly over `steady`.
        if (lyricLine[targetCol] == ' ' &&
            targetCol + 1 < lyricLine.length &&
            lyricLine[targetCol + 1] != ' ') {
          targetCol++;
        }

        if (targetCol > cursor) {
          buffer.write(lyricLine.substring(cursor, targetCol));
          cursor = targetCol;
        } else if (cursor > targetCol && buffer.isNotEmpty) {
          buffer.write(' ');
        }
        buffer.write('[${item.chord}]');
      } else {
        if (cursor < lyricLine.length) {
          buffer.write(lyricLine.substring(cursor));
          cursor = lyricLine.length;
        }
        if (buffer.isNotEmpty && !buffer.toString().endsWith(' ')) {
          buffer.write(' ');
        }
        buffer.write('[${item.chord}]');
      }
    }

    if (cursor < lyricLine.length) {
      buffer.write(lyricLine.substring(cursor));
    }

    return buffer.toString();
  }

  static String _convertParenthesizedChords(String line) {
    return line.replaceAllMapped(RegExp(r'\(([^)\s]+)\)'), (match) {
      final inner = match.group(1) ?? '';
      if (inner != 'A' && isValidChordToken(inner)) {
        return '[$inner]';
      }
      return match.group(0)!;
    });
  }

  /// Automatically generates ChordPro markup with harmonic chord progressions for raw lyrics.
  static String autoGenerateChordPro(String rawText, {String defaultKey = 'C'}) {
    final key = defaultKey.trim().isEmpty ? 'C' : defaultKey.trim();
    final cleanKey = key.replaceAll(RegExp(r'\s+(Maj|Major|m|min)$', caseSensitive: false), '');

    final cI = cleanKey.length == 1
        ? cleanKey.toUpperCase()
        : '${cleanKey[0].toUpperCase()}${cleanKey.substring(1)}';
    final cIV = transposeChord(cI, 5);
    final cV = transposeChord(cI, 7);
    final cVI = '${transposeChord(cI, 9)}m';

    final lines = rawText.split('\n');
    final buffer = StringBuffer();

    int lyricLineIndex = 0;
    bool isChorusSection = false;

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].trim();

      if (line.isEmpty) {
        buffer.writeln();
        continue;
      }

      if (line.startsWith('{') && line.endsWith('}')) {
        buffer.writeln(line);
        continue;
      }

      if (_bracketSectionHeaderRegex.hasMatch(line)) {
        isChorusSection = line.toLowerCase().contains('chorus');
        buffer.writeln(line);
        lyricLineIndex = 0;
        continue;
      }

      if (RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]').hasMatch(line)) {
        buffer.writeln(line);
        continue;
      }

      final words = line.split(RegExp(r'\s+'));
      if (words.isEmpty) {
        buffer.writeln(line);
        continue;
      }

      String chord1;
      String chord2;

      if (isChorusSection) {
        final step = lyricLineIndex % 4;
        if (step == 0) {
          chord1 = cIV;
          chord2 = cI;
        } else if (step == 1) {
          chord1 = cV;
          chord2 = cVI;
        } else if (step == 2) {
          chord1 = cIV;
          chord2 = cI;
        } else {
          chord1 = cV;
          chord2 = cI;
        }
      } else {
        final step = lyricLineIndex % 4;
        if (step == 0) {
          chord1 = cI;
          chord2 = cV;
        } else if (step == 1) {
          chord1 = cVI;
          chord2 = cIV;
        } else if (step == 2) {
          chord1 = cI;
          chord2 = cV;
        } else {
          chord1 = cVI;
          chord2 = cIV;
        }
      }

      lyricLineIndex++;

      if (words.length <= 2) {
        buffer.writeln('[$chord1]$line');
      } else {
        final mid = (words.length / 2).ceil();
        final firstHalf = words.take(mid).join(' ');
        final secondHalf = words.skip(mid).join(' ');
        buffer.writeln('[$chord1]$firstHalf [$chord2]$secondHalf');
      }
    }

    return buffer.toString();
  }

  /// Transpose a single chord name (e.g. 'G', 'D/F#', 'F#m7', 'Bbsus4') by [semitones].
  static String transposeChord(String chord, int semitones) {
    if (semitones == 0 || chord.trim().isEmpty) return chord;

    if (chord.contains('/')) {
      final parts = chord.split('/');
      if (parts.length == 2) {
        final mainChord = transposeChord(parts[0], semitones);
        final bassNote = transposeChord(parts[1], semitones);
        return '$mainChord/$bassNote';
      }
    }

    final match = RegExp(r'^([A-Ga-g][#b]?)(.*)$').firstMatch(chord.trim());
    if (match == null) return chord;

    final root = match.group(1)!;
    final suffix = match.group(2) ?? '';

    final rootNormalized = root.length == 1
        ? root.toUpperCase()
        : '${root[0].toUpperCase()}${root.substring(1)}';

    final semitone = noteToSemitone[rootNormalized];
    if (semitone == null) return chord;

    final newSemitone = (semitone + semitones) % 12;
    final normalizedIndex = newSemitone < 0 ? newSemitone + 12 : newSemitone;

    final preferFlats = !chord.contains('#') &&
        (chord.contains('b') ||
            normalizedIndex == 10 ||
            normalizedIndex == 3 ||
            chord.contains('Eb') ||
            chord.contains('Bb') ||
            chord.contains('Ab') ||
            rootNormalized == 'F' ||
            rootNormalized == 'Bb' ||
            rootNormalized == 'Eb');

    final transposedRoot = preferFlats
        ? flatNotes[normalizedIndex]
        : sharpNotes[normalizedIndex];

    return '$transposedRoot$suffix';
  }

  /// Transpose a complete key name (e.g. 'C', 'G', 'F#m', 'Eb') by [semitones].
  static String transposeKey(String key, int semitones) {
    if (semitones == 0 || key.trim().isEmpty) return key;

    final cleanKey = key.trim();
    final isMinor = cleanKey.endsWith('m') && !cleanKey.endsWith('dim');
    final isMajor = cleanKey.endsWith(' Maj') || cleanKey.endsWith(' Major');

    final rootMatch = RegExp(r'^([A-Ga-g][#b]?)').firstMatch(cleanKey);
    if (rootMatch == null) return key;

    final root = rootMatch.group(1)!;
    final transposedRoot = transposeChord(root, semitones);

    if (isMinor) {
      return '${transposedRoot}m';
    } else if (isMajor) {
      return '$transposedRoot Maj';
    }
    return transposedRoot;
  }

  /// Transpose an entire ChordPro content string by [semitones].
  static String transposeContent(String chordProContent, int semitones) {
    if (semitones == 0) return chordProContent;

    final chordRegex = RegExp(r'\[([^\]]+)\]');
    return chordProContent.replaceAllMapped(chordRegex, (match) {
      final chord = match.group(1)!;
      if (_sectionKeywordPattern.hasMatch(chord.trim())) {
        return '[$chord]';
      }
      final transposed = transposeChord(chord, semitones);
      return '[$transposed]';
    });
  }

  /// Parse ChordPro text into structured lines and segments for rendering.
  static List<ChordProLine> parseChordPro(String content) {
    final lines = content.split('\n');
    final result = <ChordProLine>[];

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();

      if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
        final inner = trimmed.substring(1, trimmed.length - 1).trim();
        final colonIdx = inner.indexOf(':');
        String name;
        String? val;
        if (colonIdx != -1) {
          name = inner.substring(0, colonIdx).trim().toLowerCase();
          val = inner.substring(colonIdx + 1).trim();
        } else {
          name = inner.toLowerCase();
        }

        final isHeader = name == 'c' || name == 'comment' || name == 'section' || name == 'soc' || name == 'eoc';
        result.add(ChordProLine(
          segments: [ChordSegment(text: val ?? inner)],
          isDirective: true,
          directiveName: name,
          directiveValue: val,
          isHeader: isHeader,
        ));
        continue;
      }

      final headerMatch = _bracketSectionHeaderRegex.firstMatch(trimmed);
      if (headerMatch != null) {
        result.add(ChordProLine(
          segments: [ChordSegment(text: headerMatch.group(1)!)],
          isDirective: true,
          directiveName: 'comment',
          directiveValue: headerMatch.group(1),
          isHeader: true,
        ));
        continue;
      }

      final segments = <ChordSegment>[];
      final regex = RegExp(r'\[([^\]]+)\]([^\[]*)');
      int lastIndex = 0;

      final firstBracket = rawLine.indexOf('[');
      if (firstBracket > 0) {
        segments.add(ChordSegment(text: rawLine.substring(0, firstBracket)));
        lastIndex = firstBracket;
      } else if (firstBracket == -1) {
        segments.add(ChordSegment(text: rawLine));
        result.add(ChordProLine(segments: segments));
        continue;
      }

      for (final match in regex.allMatches(rawLine)) {
        final chord = match.group(1);
        final text = match.group(2) ?? '';
        segments.add(ChordSegment(chord: chord, text: text));
        lastIndex = match.end;
      }

      if (lastIndex < rawLine.length && firstBracket != -1) {
        final remaining = rawLine.substring(lastIndex);
        if (remaining.isNotEmpty) {
          segments.add(ChordSegment(text: remaining));
        }
      }

      result.add(ChordProLine(segments: segments));
    }

    return result;
  }
}
