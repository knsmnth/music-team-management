import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/song_library/presentation/widgets/alphabet_scroll_indexer.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

void main() {
  group('A-Z Alphabet Navigation & Indexer Tests', () {
    testWidgets('AlphabetScrollIndexer renders full A-Z letters strip', (tester) async {
      String? selected;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 600,
              child: AlphabetScrollIndexer(
                selectedLetter: 'A',
                onLetterSelected: (letter) {
                  selected = letter;
                },
              ),
            ),
          ),
        ),
      );

      expect(find.text('#'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('G'), findsOneWidget);
      expect(find.text('M'), findsOneWidget);
      expect(find.text('Z'), findsOneWidget);

      // Tap on 'M'
      await tester.tap(find.text('M'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(selected, equals('M'));
    });

    test('Alphabetical sorting orders numbers and letters correctly', () {
      final songs = [
        const Song(id: '1', title: 'Way Maker', artist: 'Leeland', originalKey: 'E', content: ''),
        const Song(id: '2', title: '10,000 Reasons', artist: 'Matt Redman', originalKey: 'G', content: ''),
        const Song(id: '3', title: 'Amazing Grace', artist: 'Chris Tomlin', originalKey: 'G', content: ''),
        const Song(id: '4', title: 'Goodness of God', artist: 'Bethel', originalKey: 'Ab', content: ''),
      ];

      final sorted = [...songs]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));

      expect(sorted[0].title, equals('10,000 Reasons'));
      expect(sorted[1].title, equals('Amazing Grace'));
      expect(sorted[2].title, equals('Goodness of God'));
      expect(sorted[3].title, equals('Way Maker'));
    });
  });
}
