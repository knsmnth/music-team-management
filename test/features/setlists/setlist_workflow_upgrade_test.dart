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
import 'package:worship_management/features/setlists/presentation/pages/setlist_detail_page.dart';
import 'package:worship_management/features/setlists/presentation/setlist_builder_screen.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/providers/song_library_providers.dart';
import 'package:worship_management/features/song_library/presentation/song_detail_screen.dart';

const String _tinyPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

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
  Future<void> removeSongFromLibrary(String songId) async {}

  @override
  Future<void> removeSongFromLibraryBySong(Song song) async {}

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const tagalogSong = Song(
    id: 'song_lilim',
    title: 'Lilim',
    artist: 'Victory Worship',
    originalKey: 'C',
    content: '{language: Tagalog}\n[C]Sa lilim Mo',
    isLocal: true,
  );

  const bisayaSong = Song(
    id: 'song_walay',
    title: 'Walay Rason',
    artist: 'Victory Band',
    originalKey: 'G',
    content: '{language: Bisaya}\n[G]Walay rason',
    isLocal: true,
  );

  const englishSong = Song(
    id: 'song_waymaker',
    title: 'Way Maker',
    artist: 'Sinach',
    originalKey: 'E',
    content: '{language: English}\n[E]Way Maker',
    isLocal: true,
  );

  group('Setlist Workflow Upgrade Tests', () {
    testWidgets(
      'Create Setlist filters out events that already have a setlist, requires event selection, and supports Clear & Cancel',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final eventWithSetlist = Event(
          id: 'ev_taken',
          title: 'Taken Sunday Service',
          dateTime: DateTime(2026, 12, 13),
          location: 'Main Hall',
          assignedMembers: const {},
        );
        final openEvent = Event(
          id: 'ev_open',
          title: 'Open Christmas Service',
          dateTime: DateTime(2026, 12, 20),
          location: 'Main Hall',
          assignedMembers: const {},
        );

        final existingSetlist = Setlist(
          id: 'sl_taken',
          eventId: 'ev_taken',
          eventTitle: 'Taken Sunday Service',
          title: 'Taken Sunday Service Song List',
          categories: const [
            SetlistCategory(
              id: 'fast_songs',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [tagalogSong],
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final setlistRepo = _FakeSetlistRepo([existingSetlist]);
        final songRepo = _FakeSongRepo([tagalogSong, bisayaSong, englishSong]);
        final director = UserProfile(
          id: 'u_dir',
          name: 'Alex Director',
          email: 'dir@bansay.org',
          roles: {TeamRole.musicDirector},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _StubAuthNotifier(director)),
              eventsStreamProvider
                  .overrideWith((ref) => [eventWithSetlist, openEvent]),
              setlistRepositoryProvider.overrideWithValue(setlistRepo),
              songRepositoryProvider.overrideWithValue(songRepo),
              filteredSongsProvider.overrideWith(
                (ref) => Future.value([tagalogSong, bisayaSong, englishSong]),
              ),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: const SetlistBuilderScreen(eventId: ''),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Required field label (no "(Optional)"), aligned DropdownButtonFormField, Cancel + Save Setlist
        expect(find.textContaining('(Optional)'), findsNothing);
        expect(find.text('Associated Service / Event'), findsOneWidget);
        expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Save Setlist'), findsOneWidget);

        // Open event dropdown -> shows ONLY Open Christmas Service, NOT Taken Sunday Service
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        expect(find.text('Open Christmas Service (Main Hall)'), findsWidgets);
        expect(find.text('Taken Sunday Service (Main Hall)'), findsNothing);

        // Select Open Christmas Service
        await tester.tap(find.text('Open Christmas Service (Main Hall)').last);
        await tester.pumpAndSettle();

        // Tap Add Song -> verify 3-language toggle filters songs AND tapping song row previews lyrics + key before adding
        await tester.tap(find.text('Add Song').first);
        await tester.pumpAndSettle();

        expect(find.text('Tagalog'), findsOneWidget);
        expect(find.text('Bisaya'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);

        // Filter to Tagalog -> shows Lilim only
        await tester.tap(find.text('Tagalog'));
        await tester.pumpAndSettle();
        expect(find.text('Lilim'), findsOneWidget);
        expect(find.text('Walay Rason'), findsNothing);
        expect(find.text('Way Maker'), findsNothing);

        // Tap Lilim row -> opens full lyrics & Key Transposer preview with "Add to Fast Songs (Praise)"
        await tester.tap(find.text('Lilim'));
        await tester.pumpAndSettle();

        expect(find.text('Key Transposer'), findsOneWidget);
        expect(find.text('Add to Fast Songs (Praise)'), findsOneWidget);
        expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
        expect(find.byIcon(Icons.edit_note_rounded), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

        // Transpose Lilim from C -> G (-5) inside preview, then tap Add
        for (int i = 0; i < 5; i++) {
          await tester.tap(find.byIcon(Icons.remove_rounded));
          await tester.pumpAndSettle();
        }
        expect(
          find.text('Add to Fast Songs (Praise) (Key G)'),
          findsOneWidget,
        );
        await tester.tap(find.text('Add to Fast Songs (Praise) (Key G)'));
        await tester.pumpAndSettle();

        // Back in builder: Lilim appears already transposed to violet Key G!
        expect(find.text('Lilim'), findsOneWidget);
        expect(find.text('Key G'), findsOneWidget);

        // Tap Clear in AppBar -> confirm -> removes added songs
        expect(find.text('Clear'), findsOneWidget);
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();
        expect(find.text('Clear Setlist?'), findsOneWidget);
        await tester.tap(find.text('Clear All'));
        await tester.pumpAndSettle();
        expect(find.text('Lilim'), findsNothing);
      },
    );

    testWidgets(
      'Create Setlist shows empty-state notice and Create Event button when all events already have setlists',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final takenEvent = Event(
          id: 'ev_1',
          title: 'Sunday Service',
          dateTime: DateTime(2026, 12, 13),
          location: 'Main Hall',
          assignedMembers: const {},
        );
        final existingSetlist = Setlist(
          id: 'sl_1',
          eventId: 'ev_1',
          eventTitle: 'Sunday Service',
          title: 'Sunday Service Song List',
          categories: const [
            SetlistCategory(
              id: 'fast_songs',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [tagalogSong],
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final director = UserProfile(
          id: 'u_dir',
          name: 'Alex Director',
          email: 'dir@bansay.org',
          roles: {TeamRole.musicDirector},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _StubAuthNotifier(director)),
              eventsStreamProvider.overrideWith((ref) => [takenEvent]),
              setlistRepositoryProvider
                  .overrideWithValue(_FakeSetlistRepo([existingSetlist])),
              songRepositoryProvider.overrideWithValue(_FakeSongRepo([])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SetlistBuilderScreen(eventId: ''),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('All scheduled events already have a setlist'),
          findsOneWidget,
        );
        expect(find.text('Create Event'), findsOneWidget);
      },
    );

    testWidgets(
      'SetlistDetailPage hides Deadline Alert when all categories have songs, and Setlist Song View uses Previous/Next bar with no duplicate delete button',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final completedSetlist = Setlist(
          id: 'sl_complete',
          eventId: 'ev_complete',
          eventTitle: 'Complete Service',
          title: 'Complete Service Song List',
          categories: const [
            SetlistCategory(
              id: 'fast_songs',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [tagalogSong],
            ),
            SetlistCategory(
              id: 'slow_songs',
              name: 'Slow Songs (Worship)',
              icon: '🕊️',
              songs: [englishSong],
            ),
          ],
          viewers: [
            SetlistViewer(
              userId: 'u_1',
              name: 'Alex Leader',
              role: 'Worship Leader',
              avatarUrl: _tinyPng,
              viewedAt: DateTime(2026, 12, 1),
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final leader = UserProfile(
          id: 'u_1',
          name: 'Alex Leader',
          email: 'alex@bansay.org',
          roles: {TeamRole.worshipLeader},
          profileImageUrl: _tinyPng,
        );
        final setlistRepo = _FakeSetlistRepo([completedSetlist]);
        final songRepo = _FakeSongRepo([tagalogSong, englishSong]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _StubAuthNotifier(leader)),
              allProfilesProvider.overrideWith((ref) => Future.value([leader])),
              setlistRepositoryProvider.overrideWithValue(setlistRepo),
              songRepositoryProvider.overrideWithValue(songRepo),
              eventsStreamProvider.overrideWith((ref) => <Event>[]),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SetlistDetailPage(setlistId: 'sl_complete'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Zero alerts because both Fast & Slow categories have songs!
        expect(find.textContaining('Setlist Deadline Alert'), findsNothing);

        // Open first song (Lilim) -> verify modern edit icon, zero delete buttons, and Previous/Next stage bar
        await tester.tap(find.text('Lilim'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
        expect(find.byIcon(Icons.edit_note_rounded), findsNothing);
        expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);
        expect(find.text('Previous'), findsOneWidget);
        expect(find.text('Next'), findsOneWidget);
        expect(find.text('1 / 2'), findsOneWidget);

        // Tap Next -> flips cleanly to song 2 (Way Maker)
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();

        expect(find.text('Way Maker'), findsWidgets);
        expect(find.text('2 / 2'), findsOneWidget);

        // Tap Previous -> returns cleanly to song 1 (Lilim)
        await tester.tap(find.text('Previous'));
        await tester.pumpAndSettle();
        expect(find.text('Lilim'), findsWidgets);
        expect(find.text('1 / 2'), findsOneWidget);
      },
    );

    testWidgets(
      'SongDetailScreen in Song Library mode shows modern Edit icon and exactly ONE Delete button (no duplicate)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              songRepositoryProvider
                  .overrideWithValue(_FakeSongRepo([tagalogSong])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const SongDetailScreen(
                songId: 'song_lilim',
                initialSong: tagalogSong,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.edit_rounded), findsOneWidget);
        expect(find.byIcon(Icons.edit_note_rounded), findsNothing);
        // Exactly ONE delete icon (bottom bar only; duplicate header delete removed)
        expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
      },
    );
  });
}
