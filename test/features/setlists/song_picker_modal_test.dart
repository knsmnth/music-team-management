import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/setlists/presentation/setlist_builder_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Setlist Builder Song Picker Modal Tests', () {
    testWidgets('Song Picker modal displays Saved Songs and Search Online tabs', (tester) async {
      final mockSongs = [
        Song(
          id: 'saved_song_1',
          title: '10,000 Reasons (Bless the Lord)',
          artist: 'Matt Redman',
          originalKey: 'G',
          content: '[G]Bless the Lord O my soul',
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            filteredSongsProvider.overrideWith((ref) => Future.value(mockSongs)),
          ],
          child: const MaterialApp(
            home: SetlistBuilderScreen(eventId: 'test_event'),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap on "+ Add Song" in any category to open the song picker modal
      final addSongButton = find.byIcon(Icons.add_circle_outline).first;
      await tester.tap(addSongButton);
      await tester.pumpAndSettle();

      // Verify modal headers and dual-source tabs
      expect(find.text('Saved Songs'), findsOneWidget);
      expect(find.text('Search Online'), findsOneWidget);
      expect(find.text('10,000 Reasons (Bless the Lord)'), findsOneWidget);
      expect(find.text('Add'), findsWidgets);

      // Switch to Search Online tab
      await tester.tap(find.text('Search Online'));
      await tester.pumpAndSettle();

      // Verify Search Online tab is active
      expect(find.text('Search online worship catalog by title/artist...'), findsOneWidget);
    });
  });
}
