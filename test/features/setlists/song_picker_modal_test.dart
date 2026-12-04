import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/setlists/presentation/setlist_builder_screen.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';

class FakeSongRepository implements SongRepository {
  @override
  Future<List<Song>> getAllSongs() async => [];

  @override
  Future<List<Song>> searchSongs(
    String query,
    String category, {
    bool includeOnline = false,
  }) async =>
      [];

  @override
  Future<List<Song>> searchOnlineCatalog(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  }) async =>
      [];

  @override
  Map<String, int> getOnlineCatalogLanguageCounts({String query = ''}) => const {
        'All': 0,
        'Tagalog': 0,
        'Bisaya': 0,
        'English': 0,
      };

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

  Widget buildTestApp({
    required List<Song> mockSongs,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return ProviderScope(
      overrides: [
        eventsStreamProvider.overrideWith((ref) => <Event>[]),
        filteredSongsProvider.overrideWith((ref) => Future.value(mockSongs)),
        songRepositoryProvider.overrideWithValue(FakeSongRepository()),
        onlineSongsPaginationProvider.overrideWith(
          (ref) => OnlineSongsPaginationNotifier(FakeSongRepository()),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: const SetlistBuilderScreen(eventId: 'test_event'),
      ),
    );
  }

  group('Setlist Builder Redesigned UI & Song Picker Modal Tests', () {
    testWidgets(
      'enforces clean section order, uniform buttons, sticky Save Setlist, vector badges, and hides BPM',
      (tester) async {
        tester.view.physicalSize = const Size(360, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final mockSongs = [
          Song(
            id: 'saved_song_1',
            title: '10,000 Reasons (Bless the Lord)',
            artist: 'Matt Redman',
            originalKey: 'G',
            bpm: 73,
            content: '[G]Bless the Lord O my soul',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        ];

        await tester.pumpWidget(
          buildTestApp(mockSongs: mockSongs, themeMode: ThemeMode.light),
        );
        await tester.pumpAndSettle();

        // Section classification order: SETLIST DETAILS -> SONG LINEUP -> REFERENCE MEDIA
        final detailsY = tester.getCenter(find.text('SETLIST DETAILS')).dy;
        final lineupY = tester.getCenter(find.text('SONG LINEUP')).dy;
        final mediaY = tester.getCenter(find.text('REFERENCE MEDIA')).dy;
        expect(detailsY, lessThan(lineupY));
        expect(lineupY, lessThan(mediaY));

        // Double-plus bug is fixed; uniform Add buttons exist; no duplicate (+) icon button
        expect(find.text('+ Add Category'), findsNothing);
        expect(find.text('Add Category'), findsOneWidget);
        expect(find.text('Add Song'), findsNWidgets(2));
        expect(find.text('Add Link'), findsOneWidget);
        expect(find.byIcon(Icons.add_circle_outline), findsNothing);

        // Sticky bottom Save Setlist CTA sits below the main sections
        final saveY = tester.getCenter(find.text('Save Setlist')).dy;
        expect(saveY, greaterThan(detailsY));

        // Category cards use clean Material vector icons instead of raw emojis
        expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
        expect(find.byIcon(Icons.spa_rounded), findsOneWidget);

        // Tap "Add Song" on the first category to open harmonized Song Picker modal
        await tester.tap(find.text('Add Song').first);
        await tester.pumpAndSettle();

        // Verify modal headers, solid blue active tab, and zero BPM clutter
        expect(find.text('Saved Songs'), findsOneWidget);
        expect(find.text('Search Online'), findsOneWidget);
        expect(find.text('10,000 Reasons (Bless the Lord)'), findsOneWidget);
        expect(find.text('Key G'), findsOneWidget);
        expect(find.textContaining('BPM'), findsNothing);
        expect(find.text('Add'), findsWidgets);

        final savedTab = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('Saved Songs'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(
          (savedTab.decoration as BoxDecoration).color,
          AppTheme.primaryColor,
        );

        // Switch to Search Online tab -> solid blue shifts to Search Online
        await tester.tap(find.text('Search Online'));
        await tester.pumpAndSettle();

        expect(
          find.text('Search online worship catalog by title/artist...'),
          findsOneWidget,
        );
        final onlineTab = tester.widget<AnimatedContainer>(
          find
              .ancestor(
                of: find.text('Search Online'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );
        expect(
          (onlineTab.decoration as BoxDecoration).color,
          AppTheme.primaryColor,
        );

        // Switch back to Saved Songs and add the song -> verify clean song row without BPM
        await tester.tap(find.text('Saved Songs'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add').first);
        await tester.pumpAndSettle();

        expect(find.text('10,000 Reasons (Bless the Lord)'), findsOneWidget);
        expect(find.text('Key G'), findsOneWidget);
        expect(find.textContaining('BPM'), findsNothing);
      },
    );

    testWidgets('renders cleanly in Dark Mode at 360px width without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildTestApp(mockSongs: const [], themeMode: ThemeMode.dark),
      );
      await tester.pumpAndSettle();

      expect(find.text('Setlist Builder'), findsOneWidget);
      expect(find.text('SETLIST DETAILS'), findsOneWidget);
      expect(find.text('SONG LINEUP'), findsOneWidget);
      expect(find.text('REFERENCE MEDIA'), findsOneWidget);
      expect(find.text('Save Setlist'), findsOneWidget);
    });
  });
}
