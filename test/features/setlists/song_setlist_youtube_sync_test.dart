import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/profile/domain/providers/profile_provider.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/setlists/data/repositories/setlist_repository_impl.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/setlists/domain/providers/setlist_provider.dart';
import 'package:worship_management/features/setlists/presentation/pages/setlist_detail_page.dart';
import 'package:worship_management/features/setlists/presentation/setlist_builder_screen.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/song_library/domain/services/song_youtube_helper.dart';
import 'package:worship_management/features/song_library/presentation/song_detail_screen.dart';

class _StubAuthNotifier extends AuthNotifier {
  final UserProfile? _user;
  _StubAuthNotifier(this._user);

  @override
  UserProfile? build() => _user;
}

class _FakeSetlistRepo implements SetlistRepository {
  final Map<String, Setlist> store = {};

  _FakeSetlistRepo(List<Setlist> initial) {
    for (final s in initial) {
      store[s.id] = s;
    }
  }

  @override
  Future<void> deleteSetlist(String id) async => store.remove(id);

  @override
  Future<List<Setlist>> getAllSetlists() async => store.values.toList();

  @override
  Future<Setlist?> getSetlistByEventId(String eventId) async {
    for (final s in store.values) {
      if (s.eventId == eventId) return s;
    }
    return null;
  }

  @override
  Future<Setlist?> getSetlistById(String id) async => store[id];

  @override
  Future<void> recordSetlistView(String setlistId, SetlistViewer viewer) async {}

  @override
  Future<Setlist> saveSetlist(Setlist setlist) async {
    store[setlist.id] = setlist;
    return setlist;
  }
}

class _FakeSongRepo implements SongRepository {
  final List<Song> songs;
  _FakeSongRepo(this.songs);

  @override
  Future<Song> addSongToLibrary(Song song) async {
    songs.removeWhere((s) => s.id == song.id);
    songs.add(song);
    return song;
  }

  @override
  Future<List<Song>> getAllSongs() async => List<Song>.from(songs);

  @override
  Map<String, int> getOnlineCatalogLanguageCounts({String query = ''}) => const {
        'All': 0,
        'Tagalog': 0,
        'Bisaya': 0,
        'English': 0,
      };

  @override
  Future<bool> isSongInLibrary(String title, String artist) async =>
      songs.any((s) => s.title == title && s.artist == artist);

  @override
  Future<void> removeSongFromLibrary(String songId) async =>
      songs.removeWhere((s) => s.id == songId);

  @override
  Future<void> removeSongFromLibraryBySong(Song song) async =>
      songs.removeWhere((s) => s.id == song.id);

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
  Future<List<Song>> searchSongs(
    String query,
    String category, {
    bool includeOnline = false,
  }) async =>
      List<Song>.from(songs);

  @override
  Future<void> seedDummyData() async {}
}

UserProfile _leaderUser() => UserProfile(
      id: 'leader_1',
      name: 'Grace Leader',
      email: 'grace@bansay.org',
      roles: {TeamRole.musicDirector},
    );

Song _sampleSong({
  String id = 'song_lilim',
  String title = 'Lilim',
  String artist = 'Victory Worship',
  String content = '[Verse 1]\n[C]Panginoon [G]ang nais ko',
  String? youtubeUrl,
}) {
  final now = DateTime(2026, 12, 1);
  return Song(
    id: id,
    title: title,
    artist: artist,
    originalKey: 'C',
    genre: 'Worship',
    content: content,
    youtubeUrl: youtubeUrl,
    isLocal: true,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('SongYoutubeHelper & SetlistVideoAttachment unit tests', () {
    test('stores multiple links, deduplicates video IDs, strips directives, and clears youtubeUrl on last remove', () {
      final base = _sampleSong();
      final link1 = SongYoutubeHelper.fromRawUrl(
        'https://youtu.be/dQw4w9WgXcQ',
        title: 'Official Live',
      );
      final link1Duplicate = SongYoutubeHelper.fromRawUrl(
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        title: 'Duplicate Entry',
      );
      final link2 = SongYoutubeHelper.fromRawUrl(
        'https://www.youtube.com/watch?v=abcdefghijk',
        title: 'Acoustic Rehearsal',
      );

      var updated = SongYoutubeHelper.addLink(base, link1);
      updated = SongYoutubeHelper.addLink(updated, link1Duplicate);
      updated = SongYoutubeHelper.addLink(updated, link2);

      final extracted = SongYoutubeHelper.extractLinks(updated);
      expect(extracted.length, 2);
      expect(extracted[0].title, 'Official Live');
      expect(extracted[0].videoId, 'dQw4w9WgXcQ');
      expect(extracted[1].title, 'Acoustic Rehearsal');
      expect(extracted[1].videoId, 'abcdefghijk');
      expect(updated.youtubeUrl, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');

      final stripped = SongYoutubeHelper.stripYoutubeDirectives(updated.content);
      expect(stripped, base.content);
      expect(stripped.contains('{youtube:'), isFalse);

      // Remove first link -> youtubeUrl shifts to second link
      updated = SongYoutubeHelper.removeLink(updated, extracted[0]);
      expect(SongYoutubeHelper.extractLinks(updated).length, 1);
      expect(updated.youtubeUrl, 'https://www.youtube.com/watch?v=abcdefghijk');

      // Remove last link -> youtubeUrl becomes null
      updated = SongYoutubeHelper.removeLink(updated, extracted[1]);
      expect(SongYoutubeHelper.extractLinks(updated), isEmpty);
      expect(updated.youtubeUrl, isNull);
    });

    test('SetlistVideoAttachment serializes songId/songTitle and matches songs cleanly', () {
      final song = _sampleSong(id: 'song_1', title: 'Lilim');
      final other = _sampleSong(id: 'song_2', title: 'Goodness of God');

      final att = SetlistVideoAttachment(
        id: 'v1',
        url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        title: 'Lilim Live',
        videoId: 'dQw4w9WgXcQ',
        songId: 'song_1',
        songTitle: 'Lilim',
        createdAt: DateTime(2026, 12, 1),
      );

      final roundTripped = SetlistVideoAttachment.fromJson(att.toJson());
      expect(roundTripped.songId, 'song_1');
      expect(roundTripped.songTitle, 'Lilim');
      expect(roundTripped.matchesSong(song), isTrue);
      expect(roundTripped.matchesSong(other), isFalse);

      // Backward compatibility: legacy JSON without song_id/song_title
      final legacy = SetlistVideoAttachment.fromJson(const {
        'id': 'v_old',
        'url': 'https://youtu.be/dQw4w9WgXcQ',
        'title': 'Legacy Video',
      });
      expect(legacy.songId, isNull);
      expect(legacy.songTitle, isNull);
      expect(legacy.matchesSong(song), isFalse);
    });
  });

  group('Song Detail & Setlist YouTube sync widget tests', () {
    testWidgets('My Library SongDetailScreen adds and removes YouTube links and persists to repository', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final song = _sampleSong();
      final songRepo = _FakeSongRepo([song]);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            songRepositoryProvider.overrideWithValue(songRepo),
            authProvider.overrideWith(() => _StubAuthNotifier(_leaderUser())),
            allProfilesProvider.overrideWith((ref) async => [_leaderUser()]),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: SongDetailScreen(
              songId: song.id,
              initialSong: song,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Reference YouTube Links'), findsOneWidget);
      expect(find.text('Add Link'), findsOneWidget);

      await tester.tap(find.text('Add Link'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'YouTube URL *'),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Title (Optional)'),
        'Lilim Live Worship',
      );
      await tester.pump();

      await tester.tap(find.text('Save Link'));
      await tester.pumpAndSettle();

      expect(find.text('Lilim Live Worship'), findsOneWidget);
      final persisted = songRepo.songs.firstWhere((s) => s.id == song.id);
      expect(SongYoutubeHelper.extractLinks(persisted).length, 1);
      expect(persisted.youtubeUrl, 'https://www.youtube.com/watch?v=dQw4w9WgXcQ');

      // Remove the saved link
      await tester.tap(find.byTooltip('Remove YouTube link'));
      await tester.pumpAndSettle();

      expect(find.text('Lilim Live Worship'), findsNothing);
      final afterRemove = songRepo.songs.firstWhere((s) => s.id == song.id);
      expect(SongYoutubeHelper.extractLinks(afterRemove), isEmpty);
      expect(afterRemove.youtubeUrl, isNull);
    });

    testWidgets('SetlistNotifier auto-detects song YouTube links on add and keeps them when song is removed', (tester) async {
      var song = _sampleSong();
      song = SongYoutubeHelper.addLink(
        song,
        SongYoutubeHelper.fromRawUrl(
          'https://youtu.be/dQw4w9WgXcQ',
          title: 'Lilim Official',
        ),
      );
      song = SongYoutubeHelper.addLink(
        song,
        SongYoutubeHelper.fromRawUrl(
          'https://youtu.be/abcdefghijk',
          title: 'Lilim Acoustic',
        ),
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(_FakeSongRepo([song])),
          setlistRepositoryProvider.overrideWithValue(_FakeSetlistRepo([])),
          authProvider.overrideWith(() => _StubAuthNotifier(_leaderUser())),
        ],
      );
      addTearDown(container.dispose);

      // Add song directly via SetlistNotifier and verify auto-detection
      final notifier = container.read(setlistProvider('new').notifier);
      final firstCatId = container.read(setlistProvider('new')).categories.first.id;
      notifier.addSongToCategory(firstCatId, song);

      var state = container.read(setlistProvider('new'));
      expect(state.videoAttachments.length, 2);
      expect(state.videoAttachments[0].songId, song.id);
      expect(state.videoAttachments[0].songTitle, 'Lilim');
      expect(state.videoAttachments[0].title, 'Lilim Official');
      expect(state.videoAttachments[1].title, 'Lilim Acoustic');

      // Remove song from lineup -> Reference Media entries MUST remain
      notifier.removeSongFromCategory(firstCatId, 0);
      state = container.read(setlistProvider('new'));
      expect(state.allSongs, isEmpty);
      expect(state.videoAttachments.length, 2);
    });

    testWidgets('SetlistBuilder Add Link blocks empty lineup, requires Assign to Song, and supports optional save to library', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final song = _sampleSong(id: 'song_1', title: 'Lilim');
      final songRepo = _FakeSongRepo([song]);
      final event = Event(
        id: 'evt_1',
        title: 'Sunday Service',
        dateTime: DateTime(2026, 12, 6, 9, 0),
        location: 'Sanctuary',
        assignedMembers: const {},
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(songRepo),
          setlistRepositoryProvider.overrideWithValue(_FakeSetlistRepo([])),
          eventsStreamProvider.overrideWith((ref) => [event]),
          authProvider.overrideWith(() => _StubAuthNotifier(_leaderUser())),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SetlistBuilderScreen(eventId: 'new'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scroll to REFERENCE MEDIA -> tap Add Link while lineup is empty
      final addLinkFinder = find.text('Add Link');
      await tester.ensureVisible(addLinkFinder);
      await tester.tap(addLinkFinder);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Add at least one song to the Song Lineup first'),
        findsOneWidget,
      );
      final addBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Add Video'),
      );
      expect(addBtn.onPressed, isNull);

      // Close modal, add a song to the lineup, then reopen Add Link
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      final catId = container.read(setlistProvider('new')).categories.first.id;
      container.read(setlistProvider('new').notifier).addSongToCategory(catId, song);
      await tester.pumpAndSettle();

      await tester.ensureVisible(addLinkFinder);
      await tester.tap(addLinkFinder);
      await tester.pumpAndSettle();

      // Single song in lineup is auto-selected; checkbox is unchecked by default
      expect(find.text('Assign to Song *'), findsOneWidget);
      expect(find.text('Also save this link to My Song Library'), findsOneWidget);

      final modalTextFields = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(TextField),
      );
      await tester.enterText(
        modalTextFields.at(0),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.enterText(
        modalTextFields.at(1),
        'Setlist Only Video',
      );
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Video'));
      await tester.pumpAndSettle();

      var state = container.read(setlistProvider('new'));
      expect(state.videoAttachments.length, 1);
      expect(state.videoAttachments.first.songId, 'song_1');
      expect(state.videoAttachments.first.songTitle, 'Lilim');
      // Library song remains untouched when checkbox unchecked
      expect(
        SongYoutubeHelper.extractLinks(songRepo.songs.firstWhere((s) => s.id == 'song_1')),
        isEmpty,
      );

      // Now add a second link WITH "Also save this link to My Song Library" checked
      await tester.ensureVisible(addLinkFinder);
      await tester.tap(addLinkFinder);
      await tester.pumpAndSettle();

      await tester.enterText(
        modalTextFields.at(0),
        'https://youtu.be/abcdefghijk',
      );
      await tester.enterText(
        modalTextFields.at(1),
        'Saved To Library Video',
      );
      await tester.tap(find.text('Also save this link to My Song Library'));
      await tester.pump();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add Video'));
      await tester.pumpAndSettle();

      state = container.read(setlistProvider('new'));
      expect(state.videoAttachments.length, 2);
      final updatedLibSong = songRepo.songs.firstWhere((s) => s.id == 'song_1');
      final libLinks = SongYoutubeHelper.extractLinks(updatedLibSong);
      expect(libLinks.length, 1);
      expect(libLinks.first.title, 'Saved To Library Video');
    });

    testWidgets('SetlistDetailPage shows song tags on videos and passes song-specific videos into SongDetail + Next queue', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final song1 = _sampleSong(id: 'song_1', title: 'Lilim');
      final song2 = _sampleSong(
        id: 'song_2',
        title: 'Goodness of God',
        artist: 'Bethel Music',
        content: '[Verse 1]\n[G]I love You [C]Lord',
      );

      final now = DateTime(2026, 12, 1);
      const tinyPng =
          'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';
      final leader = UserProfile(
        id: 'leader_1',
        name: 'Grace Leader',
        email: 'grace@bansay.org',
        roles: {TeamRole.musicDirector},
        profileImageUrl: tinyPng,
      );
      final setlist = Setlist(
        id: 'sl_1',
        eventId: 'evt_1',
        title: 'Sunday Worship',
        eventDate: DateTime(2026, 12, 6, 9, 0),
        createdBy: 'Grace Leader',
        createdAt: now,
        updatedAt: now,
        viewers: [
          SetlistViewer(
            userId: 'leader_1',
            name: 'Grace Leader',
            role: 'Music Director',
            avatarUrl: tinyPng,
            viewedAt: now,
          ),
        ],
        categories: [
          SetlistCategory(
            id: 'cat_1',
            name: 'Slow / Worship Songs',
            songs: [song1, song2],
          ),
        ],
        videoAttachments: [
          SetlistVideoAttachment(
            id: 'v1',
            url: 'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
            title: 'Lilim Rehearsal Video',
            videoId: 'dQw4w9WgXcQ',
            songId: 'song_1',
            songTitle: 'Lilim',
            createdAt: now,
          ),
          SetlistVideoAttachment(
            id: 'v2',
            url: 'https://www.youtube.com/watch?v=abcdefghijk',
            title: 'Goodness of God Live',
            videoId: 'abcdefghijk',
            songId: 'song_2',
            songTitle: 'Goodness of God',
            createdAt: now,
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            setlistRepositoryProvider.overrideWithValue(_FakeSetlistRepo([setlist])),
            songRepositoryProvider.overrideWithValue(_FakeSongRepo([song1, song2])),
            eventsStreamProvider.overrideWith((ref) => <Event>[]),
            authProvider.overrideWith(() => _StubAuthNotifier(leader)),
            allProfilesProvider.overrideWith((ref) async => [leader]),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SetlistDetailPage(setlistId: 'sl_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Assigned video titles appear in Reference Audio & Videos
      expect(find.text('Lilim Rehearsal Video'), findsOneWidget);
      expect(find.text('Goodness of God Live'), findsOneWidget);

      // Open Song 1 from the setlist lineup (tap the song row via its artist line)
      final song1RowFinder = find.textContaining('Victory Worship');
      await tester.ensureVisible(song1RowFinder);
      await tester.tap(song1RowFinder);
      await tester.pumpAndSettle();

      // Song 1 detail shows Song 1's assigned YouTube link, not Song 2's
      expect(find.text('Lilim Rehearsal Video'), findsOneWidget);
      expect(find.text('Goodness of God Live'), findsNothing);

      // Step to Song 2 using the Next button
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      // Song 2 detail now shows Song 2's assigned YouTube link, not Song 1's
      expect(find.text('Goodness of God Live'), findsOneWidget);
      expect(find.text('Lilim Rehearsal Video'), findsNothing);
    });

    testWidgets('SetlistBuilder live-syncs YouTube links from My Library by title+artist, ignores placeholder URLs, and respects manual removal', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // Placeholder dummy URLs like example4 must be ignored
      final dummySong = _sampleSong(
        id: 'song_004',
        title: 'Goodness of God',
        artist: 'Bethel Music / Jenn Johnson',
        youtubeUrl: 'https://youtube.com/watch?v=example4',
      );
      expect(SongYoutubeHelper.extractLinks(dummySong), isEmpty);

      // Library song saved under a UUID with a real YouTube link
      final libraryGoodness = SongYoutubeHelper.addLink(
        _sampleSong(
          id: 'uuid_goodness_lib',
          title: 'Goodness of God',
          artist: 'Bethel Music / Jenn Johnson',
        ),
        SongYoutubeHelper.fromRawUrl(
          'https://youtu.be/ivUb1K0B0zE',
          title: 'Goodness Of God (LIVE) - Jenn Johnson | VICTORY',
        ),
      );
      // Online Search copy with a different ID and NO links on itself
      final onlineGoodness = _sampleSong(
        id: 'online_curated_g01',
        title: 'Goodness of God',
        artist: 'Bethel Music / Jenn Johnson',
      );

      final songRepo = _FakeSongRepo([onlineGoodness]);
      final event = Event(
        id: 'evt_pm',
        title: 'Prayer Meeting (Church)',
        dateTime: DateTime(2026, 12, 6, 18, 0),
        location: 'Church',
        assignedMembers: const {},
      );

      final container = ProviderContainer(
        overrides: [
          songRepositoryProvider.overrideWithValue(songRepo),
          setlistRepositoryProvider.overrideWithValue(_FakeSetlistRepo([])),
          eventsStreamProvider.overrideWith((ref) => [event]),
          authProvider.overrideWith(() => _StubAuthNotifier(_leaderUser())),
        ],
      );
      addTearDown(container.dispose);

      // Add onlineGoodness (no link yet) into Setlist Builder lineup
      final slowCatId = container.read(setlistProvider('new')).categories.last.id;
      container
          .read(setlistProvider('new').notifier)
          .addSongToCategory(slowCatId, onlineGoodness);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SetlistBuilderScreen(eventId: 'new'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Goodness Of God (LIVE) - Jenn Johnson | VICTORY'),
        findsNothing,
      );

      // Now save the YouTube link onto My Library copy (different ID, same title+artist)
      // and trigger library refresh — SetlistBuilder should live-detect it!
      await songRepo.addSongToLibrary(libraryGoodness);
      container.read(libraryRefreshTriggerProvider.notifier).state++;
      await tester.pumpAndSettle();

      expect(
        find.text('Goodness Of God (LIVE) - Jenn Johnson | VICTORY'),
        findsOneWidget,
      );
      expect(container.read(setlistProvider('new')).videoAttachments.length, 1);

      // User manually removes the link via X -> must NOT pop back on next refresh
      final removeBtn = find.byTooltip('Remove link');
      await tester.ensureVisible(removeBtn);
      await tester.tap(removeBtn);
      await tester.pumpAndSettle();

      expect(
        find.text('Goodness Of God (LIVE) - Jenn Johnson | VICTORY'),
        findsNothing,
      );

      // Trigger another library refresh -> dismissed link stays dismissed
      container.read(libraryRefreshTriggerProvider.notifier).state++;
      await tester.pumpAndSettle();

      expect(
        find.text('Goodness Of God (LIVE) - Jenn Johnson | VICTORY'),
        findsNothing,
      );
    });
  });
}
