import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/setlists/presentation/setlist_builder_screen.dart';

import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';

class FakeSongRepository implements SongRepository {
  @override
  Future<List<Song>> getAllSongs() async => [];

  @override
  Future<List<Song>> searchSongs(String query, String category, {bool includeOnline = false}) async => [];

  @override
  Future<List<Song>> searchOnlineCatalog(String query, {int page = 1, int limit = 20, String? startsWith}) async => [];

  @override
  Future<Song> addSongToLibrary(Song song) async => song;

  @override
  Future<void> removeSongFromLibrary(String songId) async {}

  @override
  Future<void> removeSongFromLibraryBySong(Song song) async {}

  @override
  Future<void> seedDummyData() async {}

  @override
  Future<bool> isSongInLibrary(String title, String artist) async => false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Setlist Builder Song Picker Modal Tests', () {
    testWidgets('Song Picker modal displays Saved Songs and Search Online tabs', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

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
            eventsStreamProvider.overrideWith((ref) => <Event>[]),
            filteredSongsProvider.overrideWith((ref) => Future.value(mockSongs)),
            songRepositoryProvider.overrideWithValue(FakeSongRepository()),
            onlineSongsPaginationProvider.overrideWith((ref) => OnlineSongsPaginationNotifier(FakeSongRepository())),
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
