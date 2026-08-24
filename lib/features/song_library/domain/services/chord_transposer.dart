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

  bool get isEmpty => segments.isEmpty || (segments.length == 1 && !segments.first.hasChord && segments.first.text.trim().isEmpty);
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

  /// Check if the content has any valid chord brackets
  static bool hasChords(String content) {
    final regex = RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]');
    final lines = content.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.startsWith('{') ||
          RegExp(r'^\[(Verse|Chorus|Bridge|Intro|Outro|Tag|Pre-Chorus)', caseSensitive: false).hasMatch(trimmed)) {
        continue;
      }
      if (regex.hasMatch(trimmed)) return true;
    }
    return false;
  }

  /// Automatically generates ChordPro markup with harmonic chord progressions for raw lyrics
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

      // Check if already a directive
      if (line.startsWith('{') && line.endsWith('}')) {
        buffer.writeln(line);
        continue;
      }

      // Check if section header
      if (RegExp(r'^\[(Verse|Chorus|Bridge|Intro|Outro|Tag|Pre-Chorus)', caseSensitive: false).hasMatch(line)) {
        isChorusSection = line.toLowerCase().contains('chorus');
        buffer.writeln(line);
        lyricLineIndex = 0;
        continue;
      }

      // If line already contains chords
      if (RegExp(r'\[([A-Ga-g][#b]?[^\]]*)\]').hasMatch(line)) {
        buffer.writeln(line);
        continue;
      }

      // Automatically embed chords based on harmonic progression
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

  /// Transpose a single chord name (e.g. 'G', 'D/F#', 'F#m7', 'Bbsus4') by [semitones]
  static String transposeChord(String chord, int semitones) {
    if (semitones == 0 || chord.trim().isEmpty) return chord;

    // Handle slash chords like D/F# or G/B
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
            normalizedIndex == 10 || // Bb
            normalizedIndex == 3 || // Eb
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

  /// Transpose a complete key name (e.g. 'C', 'G', 'F#m', 'Eb') by [semitones]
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

  /// Transpose an entire ChordPro content string by [semitones]
  static String transposeContent(String chordProContent, int semitones) {
    if (semitones == 0) return chordProContent;

    final chordRegex = RegExp(r'\[([^\]]+)\]');
    return chordProContent.replaceAllMapped(chordRegex, (match) {
      final chord = match.group(1)!;
      // Do not transpose section headers like [Chorus] or [Verse 1]
      if (RegExp(r'^(Verse|Chorus|Bridge|Intro|Outro|Tag|Pre-Chorus)', caseSensitive: false).hasMatch(chord)) {
        return '[$chord]';
      }
      final transposed = transposeChord(chord, semitones);
      return '[$transposed]';
    });
  }

  /// Parse ChordPro text into structured lines and segments for rendering
  static List<ChordProLine> parseChordPro(String content) {
    final lines = content.split('\n');
    final result = <ChordProLine>[];

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();

      // Check for ChordPro directive: {directive: value} or {directive}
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

      // Check for section headers like [Chorus], [Verse 1], [Bridge]
      final headerMatch = RegExp(r'^\[(Verse \d+|Chorus|Bridge|Intro|Outro|Pre-Chorus|Tag|Interlude|V\d+|C\d+|B\d+)\]$', caseSensitive: false).firstMatch(trimmed);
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

      // Parse standard lyric line with inline [Chord] tags
      final segments = <ChordSegment>[];
      final regex = RegExp(r'\[([^\]]+)\]([^\[]*)');
      int lastIndex = 0;

      // Leading text before the first chord
      final firstBracket = rawLine.indexOf('[');
      if (firstBracket > 0) {
        segments.add(ChordSegment(text: rawLine.substring(0, firstBracket)));
        lastIndex = firstBracket;
      } else if (firstBracket == -1) {
        // Line has no chords at all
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
