import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/song_library/domain/services/chord_transposer.dart';

void main() {
  group('ChordTransposer - Transposition Tests', () {
    test('transposes basic single chords correctly', () {
      expect(ChordTransposer.transposeChord('C', 2), equals('D'));
      expect(ChordTransposer.transposeChord('G', 2), equals('A'));
      expect(ChordTransposer.transposeChord('A', -2), equals('G'));
      expect(ChordTransposer.transposeChord('E', 1), equals('F'));
      expect(ChordTransposer.transposeChord('B', 1), equals('C'));
    });

    test('transposes chords with suffixes correctly', () {
      expect(ChordTransposer.transposeChord('Am7', 2), equals('Bm7'));
      expect(ChordTransposer.transposeChord('Dsus4', 2), equals('Esus4'));
      expect(ChordTransposer.transposeChord('C#m', 2), equals('D#m'));
      expect(ChordTransposer.transposeChord('Fmaj7', 2), equals('Gmaj7'));
    });

    test('transposes slash chords correctly', () {
      expect(ChordTransposer.transposeChord('D/F#', 2), equals('E/G#'));
      expect(ChordTransposer.transposeChord('G/B', 2), equals('A/C#'));
      expect(ChordTransposer.transposeChord('C/E', -2), equals('Bb/D'));
    });

    test('transposes full song keys correctly', () {
      expect(ChordTransposer.transposeKey('C', 2), equals('D'));
      expect(ChordTransposer.transposeKey('G', 5), equals('C'));
      expect(ChordTransposer.transposeKey('Em', 2), equals('F#m'));
      expect(ChordTransposer.transposeKey('D Maj', 2), equals('E Maj'));
    });

    test('transposes entire ChordPro formatted string correctly', () {
      const input = '[C]Amazing [G]grace how [Am]sweet the [F]sound\nThat [C]saved a [G]wretch like [C]me';
      final transposed = ChordTransposer.transposeContent(input, 2);
      expect(
        transposed,
        equals('[D]Amazing [A]grace how [Bm]sweet the [G]sound\nThat [D]saved a [A]wretch like [D]me'),
      );
    });
  });

  group('ChordProParser - Parsing Tests', () {
    test('parses ChordPro inline bracket chords correctly', () {
      const line = '[G]Amazing [D/F#]grace how [Em]sweet';
      final parsed = ChordTransposer.parseChordPro(line);

      expect(parsed.length, equals(1));
      final segments = parsed.first.segments;
      expect(segments.length, equals(3));
      expect(segments[0].chord, equals('G'));
      expect(segments[0].text, equals('Amazing '));
      expect(segments[1].chord, equals('D/F#'));
      expect(segments[1].text, equals('grace how '));
      expect(segments[2].chord, equals('Em'));
      expect(segments[2].text, equals('sweet'));
    });

    test('parses ChordPro directives and section headers', () {
      const content = '''{title: Living Hope}
{artist: Phil Wickham}

[Verse 1]
[Eb]How great the chasm

[Chorus]
Hallelujah''';

      final lines = ChordTransposer.parseChordPro(content);
      expect(lines.length, equals(8));
      expect(lines[0].isDirective, isTrue);
      expect(lines[0].directiveName, equals('title'));
      expect(lines[0].directiveValue, equals('Living Hope'));

      // [Verse 1] header
      expect(lines[3].isHeader, isTrue);
      expect(lines[3].directiveValue, equals('Verse 1'));
    });
  });
}
