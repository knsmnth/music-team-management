import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/utils/uuid_helper.dart';
import 'package:worship_management/features/song_library/data/datasources/local_song_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/music_metadata_remote_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/supabase_song_data_source.dart';
import 'package:worship_management/features/song_library/data/models/song_collection.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/song_library/domain/services/song_artwork_helper.dart';
import 'package:worship_management/features/song_library/domain/services/song_language_helper.dart';
import 'package:worship_management/features/song_library/presentation/add_edit_song_screen.dart';
import 'package:worship_management/features/song_library/presentation/widgets/chord_pro_view.dart';
import 'package:worship_management/features/song_library/presentation/widgets/song_cover_image.dart';

class _InMemoryLocalSongDataSource implements LocalSongDataSource {
  final List<SongCollection> items = [];
  int nextIsarId = 100;

  @override
  Future<void> addSong(SongCollection song) async {
    final idx = items.indexWhere((s) => s.isarId == song.isarId && song.isarId > 0);
    if (idx >= 0) {
      items[idx] = song;
    } else {
      if (song.isarId <= 0) {
        song.isarId = nextIsarId++;
      }
      items.add(song);
    }
  }

  @override
  Future<void> deleteSong(String id) async {}

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {}

  @override
  Future<List<SongCollection>> getAllSongs() async => List<SongCollection>.from(items);

  @override
  Future<List<SongCollection>> searchSongs(String query, String category) async =>
      List<SongCollection>.from(items);

  @override
  Future<void> seedDummyData() async {}
}

class _StubRemoteSongDataSource implements MusicMetadataRemoteDataSource {
  @override
  Future<SongModel?> fetchSongDetails(String title, String artist) async => null;

  @override
  Future<List<SongModel>> searchOnlineSongs(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
  }) async =>
      const [];
}

class _StubSupabaseSongDataSource implements SupabaseSongDataSource {
  final List<SongModel> remoteSongs = [];
  final List<SongModel> savedSongs = [];
  SongModel? lastSaved;

  @override
  Future<void> deleteSong(String id) async {}

  @override
  Future<List<SongModel>> getSongs() async => remoteSongs;

  @override
  Future<SongModel> saveSong(SongModel song) async {
    final persisted = song.id.startsWith('custom_')
        ? SongModel.fromEntity(
            song.copyWith(id: UuidHelper.deterministicUuid(song.id)),
          )
        : song;
    lastSaved = persisted;
    savedSongs.add(persisted);
    return persisted;
  }
}

void main() {
  group('Song Entity & Model Tests', () {
    test('Song model parses from JSON matching Supabase schema correctly', () {
      final json = {
        'id': 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        'title': 'Way Maker',
        'artist': 'Sinach',
        'original_key': 'E',
        'bpm': 68,
        'time_signature': '4/4',
        'genre': 'Worship',
        'content': '[E]You are here, moving in our [B]midst',
        'transpose_offset': 0,
        'ccli_number': '7115744',
        'created_at': '2026-08-24T12:00:00Z',
        'updated_at': '2026-08-24T12:00:00Z',
      };

      final model = SongModel.fromJson(json);

      expect(model.id, equals('a1b2c3d4-e5f6-7890-abcd-ef1234567890'));
      expect(model.title, equals('Way Maker'));
      expect(model.artist, equals('Sinach'));
      expect(model.originalKey, equals('E'));
      expect(model.bpm, equals(68));
      expect(model.timeSignature, equals('4/4'));
      expect(model.genre, equals('Worship'));
      expect(model.content, equals('[E]You are here, moving in our [B]midst'));
      expect(model.ccliNumber, equals('7115744'));
      expect(model.hasChords, isTrue);
    });

    test('Song model generates Supabase JSON matching column constraints', () {
      const song = Song(
        id: 'a1b2c3d4-e5f6-7890-abcd-ef1234567890',
        title: 'Living Hope',
        artist: 'Phil Wickham',
        originalKey: 'Eb',
        bpm: 71,
        timeSignature: '4/4',
        genre: 'Praise',
        content: '[Eb]How great the chasm',
        transposeOffset: 2,
        ccliNumber: '7106807',
        thumbnailUrl: 'https://example.com/living-hope.jpg',
      );

      final model = SongModel.fromEntity(song);
      final json = model.toSupabaseJson();

      expect(json['title'], equals('Living Hope'));
      expect(json['artist'], equals('Phil Wickham'));
      expect(json['original_key'], equals('Eb'));
      expect(json['bpm'], equals(71));
      expect(json['time_signature'], equals('4/4'));
      expect(json['genre'], equals('Praise'));
      expect(json['content'], equals('[Eb]How great the chasm'));
      expect(json['transpose_offset'], equals(2));
      expect(json['ccli_number'], equals('7106807'));
      expect(json['thumbnail_url'], equals('https://example.com/living-hope.jpg'));
    });

    test('SongArtworkHelper resolves explicit URLs, YouTube thumbnails, and curated fallbacks', () {
      const explicitSong = Song(
        id: '1',
        title: 'Custom',
        artist: 'Artist',
        content: '',
        thumbnailUrl: 'https://example.com/custom.jpg',
      );
      expect(
        SongArtworkHelper.resolveCoverUrl(explicitSong),
        equals('https://example.com/custom.jpg'),
      );

      const youtubeSong = Song(
        id: '2',
        title: 'Lilim',
        artist: 'Victory Worship',
        content: '',
        youtubeUrl: 'https://youtu.be/dQw4w9WgXcQ',
      );
      expect(
        SongArtworkHelper.resolveCoverUrl(youtubeSong),
        equals('https://img.youtube.com/vi/dQw4w9WgXcQ/hqdefault.jpg'),
      );

      const fallbackSong = Song(
        id: '3',
        title: 'Walay Rason',
        artist: 'Victory Band',
        genre: 'Worship',
        content: '',
      );
      final resolved = SongArtworkHelper.resolveCoverUrl(fallbackSong);
      expect(resolved, startsWith('https://'));
      expect(resolved, equals(SongArtworkHelper.resolveCoverUrl(fallbackSong)));
    });

    test('SongRepositoryImpl backfills missing thumbnailUrl in getAllSongs and addSongToLibrary', () async {
      final local = _InMemoryLocalSongDataSource();
      local.items.add(
        SongCollection.fromDomain(
          const Song(
            id: 'local_1',
            title: 'Walay Rason',
            artist: 'Victory Band',
            genre: 'Worship',
            content: '[C]Walay rason',
          ),
        )..isarId = 1,
      );

      final supabase = _StubSupabaseSongDataSource();
      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _StubRemoteSongDataSource(),
        supabaseDataSource: supabase,
      );

      final songs = await repo.getAllSongs();
      expect(songs, hasLength(1));
      expect(songs.first.thumbnailUrl, isNotNull);
      expect(songs.first.thumbnailUrl, isNotEmpty);
      expect(local.items, hasLength(1));
      expect(local.items.first.thumbnailUrl, equals(songs.first.thumbnailUrl));

      final added = await repo.addSongToLibrary(
        const Song(
          id: 'custom_1',
          title: 'Lilim',
          artist: 'Victory Worship',
          genre: 'Worship',
          content: '[C]Sa lilim Mo',
        ),
      );
      expect(added.thumbnailUrl, isNotNull);
      expect(supabase.lastSaved?.thumbnailUrl, equals(added.thumbnailUrl));
    });

    testWidgets('SongCoverImage renders base64 and fallback artwork cleanly', (tester) async {
      final pixelBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
      final dataUrl = 'data:image/png;base64,${base64Encode(pixelBytes)}';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                SongCoverImage(
                  thumbnailUrl: dataUrl,
                  title: 'Base64 Song',
                ),
                const SongCoverImage(
                  thumbnailUrl: null,
                  title: 'No Url Song',
                  genre: 'Worship',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SongCoverImage), findsNWidgets(2));
      expect(find.byType(Image), findsNWidgets(2));
    });

    test('SongModel.toSupabaseJson assigns deterministic UUID for custom_ song IDs', () {
      const customSong = Song(
        id: 'custom_1760000000',
        title: 'Walay Rason',
        artist: 'Victory Band',
        content: '[C]Walay rason',
      );
      final json = SongModel.fromEntity(customSong).toSupabaseJson();
      expect(json['id'], equals(UuidHelper.deterministicUuid('custom_1760000000')));
      expect(UuidHelper.isValidUuid(json['id'] as String?), isTrue);
    });

    test('getAllSongs pulls new/edited remote songs, retries offline custom songs, and skips dummy seeds', () async {
      final local = _InMemoryLocalSongDataSource();
      // Starter dummy song (should NOT be auto-uploaded)
      local.items.add(
        SongCollection.fromDomain(
          Song(
            id: 'song_001',
            title: 'Way Maker',
            artist: 'Sinach',
            content: '[E]Way Maker',
            updatedAt: DateTime(2026, 12, 1),
          ),
        )..isarId = 1,
      );
      // Offline-created custom song (should be retried when online)
      local.items.add(
        SongCollection.fromDomain(
          Song(
            id: 'custom_999',
            title: 'Offline Song',
            artist: 'Local Team',
            genre: 'Worship',
            content: '[G]Offline lyrics',
            updatedAt: DateTime(2026, 12, 1),
          ),
        )..isarId = 2,
      );
      // Locally cached remote song with older timestamp
      const remoteUuid = '77777777-7777-4777-a777-777777777777';
      local.items.add(
        SongCollection.fromDomain(
          Song(
            id: remoteUuid,
            title: 'Shared Song',
            artist: 'Church Band',
            genre: 'Praise',
            content: '[C]Old lyrics',
            updatedAt: DateTime(2026, 12, 1, 8, 0),
          ),
        )..isarId = 3,
      );

      final supabase = _StubSupabaseSongDataSource();
      supabase.remoteSongs.addAll([
        SongModel(
          id: remoteUuid,
          title: 'Shared Song',
          artist: 'Church Band',
          genre: 'Praise',
          content: '[D]Updated lyrics from another device',
          thumbnailUrl: 'https://example.com/updated.jpg',
          updatedAt: DateTime(2026, 12, 1, 9, 0),
        ),
        SongModel(
          id: '88888888-8888-4888-a888-888888888888',
          title: 'Brand New Remote Song',
          artist: 'Another Leader',
          genre: 'Worship',
          content: '[A]New song',
          updatedAt: DateTime(2026, 12, 1, 9, 30),
        ),
      ]);

      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _StubRemoteSongDataSource(),
        supabaseDataSource: supabase,
      );

      final songs = await repo.getAllSongs();

      // 4 total songs (no duplicates)
      expect(songs, hasLength(4));
      expect(local.items, hasLength(4));

      // Edited remote song updated locally
      final updated = songs.firstWhere((s) => s.id == remoteUuid);
      expect(updated.content, equals('[D]Updated lyrics from another device'));
      expect(updated.thumbnailUrl, equals('https://example.com/updated.jpg'));

      // Brand-new song from another device appeared
      expect(songs.any((s) => s.title == 'Brand New Remote Song'), isTrue);

      // Only the offline custom song was retried to Supabase (NOT song_001 dummy starter)
      expect(supabase.savedSongs, hasLength(1));
      expect(supabase.savedSongs.first.title, equals('Offline Song'));
      expect(UuidHelper.isValidUuid(supabase.savedSongs.first.id), isTrue);
    });

    test('filteredSongsProvider syncs Supabase songs and filters locally by query/category', () async {
      final local = _InMemoryLocalSongDataSource();
      final supabase = _StubSupabaseSongDataSource();
      supabase.remoteSongs.add(
        SongModel(
          id: '99999999-9999-4999-a999-999999999999',
          title: 'Another Device Song',
          artist: 'Team B',
          genre: 'Grace',
          content: '[G]Grace',
          updatedAt: DateTime(2026, 12, 1),
        ),
      );
      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _StubRemoteSongDataSource(),
        supabaseDataSource: supabase,
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final allFiltered = await container.read(filteredSongsProvider.future);
      expect(allFiltered.any((s) => s.title == 'Another Device Song'), isTrue);

      container.read(selectedFilterProvider.notifier).state = 'Worship';
      final worshipOnly = await container.read(filteredSongsProvider.future);
      expect(worshipOnly, isEmpty);

      container.read(selectedFilterProvider.notifier).state = 'Grace';
      container.read(searchQueryProvider.notifier).state = 'Device';
      final matched = await container.read(filteredSongsProvider.future);
      expect(matched, hasLength(1));
    });
  });

  group('SongLanguageHelper and language filtering', () {
    test('normalizes language aliases including tagog and cebuano', () {
      expect(SongLanguageHelper.normalizeLanguage('tagalog'), 'Tagalog');
      expect(SongLanguageHelper.normalizeLanguage('tagog'), 'Tagalog');
      expect(SongLanguageHelper.normalizeLanguage('Filipino'), 'Tagalog');
      expect(SongLanguageHelper.normalizeLanguage('bisaya'), 'Bisaya');
      expect(SongLanguageHelper.normalizeLanguage('Cebuano'), 'Bisaya');
      expect(SongLanguageHelper.normalizeLanguage('Visayan'), 'Bisaya');
      expect(SongLanguageHelper.normalizeLanguage('english'), 'English');
      expect(SongLanguageHelper.normalizeLanguage('unknown'), isNull);
    });

    test('resolves explicit directive first and auto-detects legacy songs', () {
      const explicitBisaya = Song(
        id: 'lang-1',
        title: 'English Looking Title',
        artist: 'Hillsong Worship',
        content: '{language: Bisaya}\n[C]Sample line',
      );
      expect(SongLanguageHelper.resolveLanguage(explicitBisaya), 'Bisaya');

      const detectedBisaya = Song(
        id: 'lang-2',
        title: 'Walay Rason',
        artist: 'Victory Band',
        content: '[G]Ikaw lamang ang gisaligan',
      );
      expect(SongLanguageHelper.resolveLanguage(detectedBisaya), 'Bisaya');

      const detectedTagalog = Song(
        id: 'lang-3',
        title: 'Lilim',
        artist: 'Victory Worship',
        content: '[D]Panginoon ikaw ang pag-asa',
      );
      expect(SongLanguageHelper.resolveLanguage(detectedTagalog), 'Tagalog');

      const fallbackEnglish = Song(
        id: 'lang-4',
        title: 'Way Maker',
        artist: 'Sinach',
        content: '[E]You are here moving in our midst',
      );
      expect(SongLanguageHelper.resolveLanguage(fallbackEnglish), 'English');
    });

    test('strips and applies {language: ...} directive cleanly', () {
      const raw = '{title: Sample}\n{language: Tagalog}\n{language: Bisaya}\n[C]Hello';
      final stripped = SongLanguageHelper.stripLanguageDirective(raw);
      expect(stripped, '{title: Sample}\n[C]Hello');

      final applied = SongLanguageHelper.applyLanguageDirective(stripped, 'Bisaya');
      expect(applied, '{language: Bisaya}\n{title: Sample}\n[C]Hello');
      expect(SongLanguageHelper.extractExplicitLanguage(applied), 'Bisaya');
    });

    test('filteredSongsProvider filters by selectedLanguageProvider and genre', () async {
      final local = _InMemoryLocalSongDataSource();
      final supabase = _StubSupabaseSongDataSource();
      supabase.remoteSongs.addAll([
        SongModel(
          id: '11111111-1111-4111-a111-111111111111',
          title: 'Dakilang Katapatan',
          artist: 'Musikatha',
          genre: 'Worship',
          content: '{language: Tagalog}\n[C]Sadyang kay buti',
          updatedAt: DateTime(2026, 12, 1),
        ),
        SongModel(
          id: '22222222-2222-4222-a222-222222222222',
          title: 'Kanimo Lamang',
          artist: 'Victory Band',
          genre: 'Praise',
          content: '{language: Bisaya}\n[G]Daygon Ka',
          updatedAt: DateTime(2026, 12, 1),
        ),
      ]);
      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _StubRemoteSongDataSource(),
        supabaseDataSource: supabase,
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      container.read(selectedLanguageProvider.notifier).state = 'Tagalog';
      final tagalogSongs = await container.read(filteredSongsProvider.future);
      expect(tagalogSongs.map((s) => s.title), ['Dakilang Katapatan']);

      container.read(selectedLanguageProvider.notifier).state = 'Bisaya';
      container.read(selectedFilterProvider.notifier).state = 'Praise';
      final bisayaPraise = await container.read(filteredSongsProvider.future);
      expect(bisayaPraise.map((s) => s.title), ['Kanimo Lamang']);

      container.read(selectedFilterProvider.notifier).state = 'Worship';
      final bisayaWorship = await container.read(filteredSongsProvider.future);
      expect(bisayaWorship, isEmpty);
    });

    testWidgets('ChordProView hides {language: ...} directive', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChordProView(
              content: '{language: Bisaya}\n{title: Walay Rason}\n[G]Ikaw lamang',
            ),
          ),
        ),
      );

      expect(find.textContaining('language'), findsNothing);
      expect(find.textContaining('Ikaw lamang'), findsOneWidget);
    });

    testWidgets('AddEditSongScreen renders Language Category picker and strips directive in editor', (tester) async {
      const existing = Song(
        id: 'edit-lang-1',
        title: 'Walay Rason',
        artist: 'Victory Band',
        genre: 'Worship',
        content: '{language: Bisaya}\n[G]Ikaw lamang',
      );

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddEditSongScreen(existingSong: existing),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Bisaya'), findsOneWidget);
      expect(find.textContaining('{language: Bisaya}'), findsNothing);
      expect(find.textContaining('[G]Ikaw lamang'), findsOneWidget);

      await tester.tap(find.text('Bisaya'));
      await tester.pumpAndSettle();

      expect(find.text('Tagalog'), findsOneWidget);
      expect(find.text('Bisaya'), findsWidgets);
      expect(find.text('English'), findsOneWidget);
    });
  });
}
