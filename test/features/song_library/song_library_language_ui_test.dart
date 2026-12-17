import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/song_library/data/datasources/local_song_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/music_metadata_remote_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/supabase_song_data_source.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/presentation/song_library_screen.dart';
import 'package:worship_management/features/song_library/presentation/widgets/alphabet_scroll_indexer.dart';

const String _tinyPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

class _InMemoryLocalSongs implements LocalSongDataSource {
  final List<Song> songs;
  _InMemoryLocalSongs(this.songs);

  @override
  Future<void> addSong(Song song) async {
    songs.add(song);
  }

  @override
  Future<void> deleteSong(String id) async {
    songs.removeWhere((s) => s.id == id);
  }

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {
    songs.removeWhere((s) => s.title == title && s.artist == artist);
  }

  @override
  Future<List<Song>> getAllSongs() async => List<Song>.from(songs);

  @override
  Future<List<Song>> searchSongs(String query, String category) async =>
      List<Song>.from(songs);

  @override
  Future<void> seedDummyData() async {}
}

class _OfflineSafeRemoteCatalog extends MusicMetadataRemoteDataSourceImpl {
  _OfflineSafeRemoteCatalog() : super(Dio());

  @override
  Future<List<SongModel>> searchOnlineSongs(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  }) async {
    final results = await super.searchOnlineSongs(
      query,
      page: page,
      limit: limit,
      startsWith: startsWith,
      language: language,
    );
    return results
        .map(
          (s) => SongModel(
            id: s.id,
            title: s.title,
            artist: s.artist,
            originalKey: s.originalKey,
            bpm: s.bpm,
            timeSignature: s.timeSignature,
            genre: s.genre,
            content: s.content,
            thumbnailUrl: _tinyPng,
          ),
        )
        .toList();
  }
}

class _StubSupabaseSongs implements SupabaseSongDataSource {
  @override
  Future<void> deleteSong(String id) async {}

  @override
  Future<List<SongModel>> getSongs() async => const [];

  @override
  Future<SongModel> saveSong(SongModel song) async => song;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildSongLibraryApp({ThemeMode themeMode = ThemeMode.dark}) {
    final local = _InMemoryLocalSongs([
      const Song(
        id: 'loc_1',
        title: 'Way Maker',
        artist: 'Sinach',
        originalKey: 'E',
        bpm: 68,
        genre: 'Worship',
        content: '{language: English}\n[E]Way Maker',
        thumbnailUrl: _tinyPng,
        isLocal: true,
      ),
      const Song(
        id: 'loc_2',
        title: 'Lilim',
        artist: 'Victory Worship',
        originalKey: 'C',
        bpm: 68,
        genre: 'Worship',
        content: '{language: Tagalog}\n[C]Sa lilim Mo',
        thumbnailUrl: _tinyPng,
        isLocal: true,
      ),
      const Song(
        id: 'loc_3',
        title: 'Walay Rason',
        artist: 'Victory Band',
        originalKey: 'C',
        bpm: 72,
        genre: 'Praise',
        content: '{language: Bisaya}\n[C]Walay rason',
        thumbnailUrl: _tinyPng,
        isLocal: true,
      ),
    ]);

    final repo = SongRepositoryImpl(
      localDataSource: local,
      musicMetadataRemoteDataSource: _OfflineSafeRemoteCatalog(),
      supabaseDataSource: _StubSupabaseSongs(),
    );

    return ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: const SongLibraryScreen(),
      ),
    );
  }

  group('SongLibraryScreen Redesigned Hierarchy, 3-Language Toggle & Cards Tests', () {
    testWidgets('enforces clean top hierarchy, 3-language toggle (tap again for all), hides BPM, and shows smart A-Z rail', (tester) async {
      tester.view.physicalSize = const Size(360, 820);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildSongLibraryApp(themeMode: ThemeMode.dark));
      await tester.pumpAndSettle();

      // Single labeled "New Song" CTA in header, no bottom FAB, no genre filters, no "All Songs" button
      expect(find.text('New Song'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('All Songs'), findsNothing);
      expect(find.text('Worship'), findsNothing);
      expect(find.text('Praise'), findsNothing);
      expect(find.text('Acoustic'), findsNothing);
      expect(find.text('Rock'), findsNothing);

      // BPM is hidden; redundant "In Library" badge is gone in My Library
      expect(find.textContaining('BPM'), findsNothing);
      expect(find.text('In Library'), findsNothing);
      expect(find.text('Key E'), findsOneWidget);

      // Verify vertical hierarchy: Mode Switch above Search Bar above Language Toggle
      final modeY = tester.getCenter(find.text('Team Library')).dy;
      final searchY = tester.getCenter(find.byType(TextField)).dy;
      final langY = tester.getCenter(find.text('Tagalog').first).dy;
      expect(modeY, lessThan(searchY));
      expect(searchY, lessThan(langY));

      // Language toggle buttons are >= 50dp tall, senior-friendly, and have NO count numbers inside
      final tagalogBtnFinder = find
          .ancestor(
            of: find.text('Tagalog').first,
            matching: find.byType(InkWell),
          )
          .first;
      final tagalogBtnSize = tester.getSize(tagalogBtnFinder);
      expect(tagalogBtnSize.height, greaterThanOrEqualTo(50.0));
      expect(
        find.descendant(of: tagalogBtnFinder, matching: find.textContaining('song')),
        findsNothing,
      );

      // Summary line below the language buttons still shows the visible count
      expect(find.text('Showing all 3 songs'), findsOneWidget);

      // Smart A-Z rail is hidden when < 8 songs (only 3 local songs)
      expect(find.byType(AlphabetScrollIndexer), findsNothing);

      // Tap Bisaya -> filters to Walay Rason only
      await tester.tap(find.text('Bisaya').first);
      await tester.pumpAndSettle();
      expect(find.text('Walay Rason'), findsOneWidget);
      expect(find.text('Way Maker'), findsNothing);

      // Tap Bisaya AGAIN -> un-highlights and restores all songs
      await tester.tap(find.text('Bisaya').first);
      await tester.pumpAndSettle();
      expect(find.text('Walay Rason'), findsOneWidget);
      expect(find.text('Way Maker'), findsOneWidget);
      expect(find.text('Lilim'), findsOneWidget);

      // Switch to Online Catalog -> smart A-Z rail appears (56+ online songs),
      // Agnus Dei shows fixed Key A (not Key Worship), and + Save / Saved badges render cleanly
      await tester.tap(find.text('Online Catalog'));
      await tester.pumpAndSettle();

      expect(find.byType(AlphabetScrollIndexer), findsOneWidget);
      expect(find.text('Key Worship'), findsNothing);
      expect(find.text('Key A'), findsWidgets);
      expect(find.text('Save'), findsWidgets);

      // Tap Tagalog in Online Search -> loads curated Tagalog songs
      await tester.tap(find.text('Tagalog').first);
      await tester.pumpAndSettle();
      expect(find.text('Banal Mong Tahanan'), findsOneWidget);
      expect(find.text('Dakilang Katapatan'), findsOneWidget);

      // Tap Tagalog again -> un-highlights and shows all online songs again
      await tester.tap(find.text('Tagalog').first);
      await tester.pumpAndSettle();
      expect(find.text('10,000 Reasons (Bless the Lord)'), findsOneWidget);
    });

    testWidgets('shows Search All Languages fallback button when online query has 0 matches in chosen language', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildSongLibraryApp(themeMode: ThemeMode.light));
      await tester.pumpAndSettle();

      // Active navigation tab ("Team Library") uses solid brand blue with white text in Light Mode too
      final myLibraryTab = tester.widget<AnimatedContainer>(
        find
            .ancestor(
              of: find.text('Team Library'),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect((myLibraryTab.decoration as BoxDecoration).color, AppTheme.primaryColor);
      expect(tester.widget<Text>(find.text('Team Library')).style?.color, Colors.white);

      await tester.tap(find.text('Online Catalog'));
      await tester.pumpAndSettle();

      final onlineTab = tester.widget<AnimatedContainer>(
        find
            .ancestor(
              of: find.text('Online Catalog'),
              matching: find.byType(AnimatedContainer),
            )
            .first,
      );
      expect((onlineTab.decoration as BoxDecoration).color, AppTheme.primaryColor);
      expect(tester.widget<Text>(find.text('Online Catalog')).style?.color, Colors.white);

      await tester.tap(find.text('Bisaya').first);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Way Maker');
      await tester.pumpAndSettle();

      expect(find.text('Search All Languages'), findsOneWidget);

      await tester.tap(find.text('Search All Languages'));
      await tester.pumpAndSettle();

      expect(find.text('Sinach / Leeland'), findsOneWidget);
      expect(find.text('Way Maker'), findsWidgets);
    });
  });
}
