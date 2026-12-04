import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

const String _tinyPng =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

class _StubAuthNotifier extends AuthNotifier {
  final UserProfile? _user;
  _StubAuthNotifier(this._user);

  @override
  UserProfile? build() => _user;
}

class _InMemorySetlistRepo implements SetlistRepository {
  final Map<String, Setlist> store = {};
  int saveCalls = 0;

  _InMemorySetlistRepo(List<Setlist> initial) {
    for (final s in initial) {
      store[s.id] = s;
    }
  }

  @override
  Future<void> deleteSetlist(String id) async {
    store.remove(id);
  }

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
    saveCalls++;
    store[setlist.id] = setlist;
    return setlist;
  }
}

class _InMemorySongRepo implements SongRepository {
  final List<Song> songs;
  int addCalls = 0;

  _InMemorySongRepo(this.songs);

  @override
  Future<Song> addSongToLibrary(Song song) async {
    addCalls++;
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

  const baseSong = Song(
    id: 'song_10k',
    title: '10,000 Reasons',
    artist: 'Matt Redman',
    originalKey: 'G',
    transposeOffset: 0,
    content: '{title: 10,000 Reasons}\n[G]Bless the Lord O my [D]soul',
    isLocal: true,
  );

  group('Setlist-Scoped Key Transposer Badge Sync', () {
    testWidgets(
      'editing Key Transposer from SetlistDetailPage updates only that setlist badge and preserves Song Library & other setlists',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final setlistA = Setlist(
          id: 'setlist_a',
          eventId: 'ev_a',
          eventTitle: 'Sunday Service A',
          title: 'Sunday Morning A',
          categories: const [
            SetlistCategory(
              id: 'cat_fast',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [baseSong],
            ),
          ],
          viewers: [
            SetlistViewer(
              userId: 'u_1',
              name: 'Alex Leader',
              role: 'Song Leader',
              avatarUrl: _tinyPng,
              viewedAt: DateTime(2026, 12, 1),
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final setlistB = Setlist(
          id: 'setlist_b',
          eventId: 'ev_b',
          eventTitle: 'Sunday Service B',
          title: 'Sunday Evening B',
          categories: const [
            SetlistCategory(
              id: 'cat_fast',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [baseSong],
            ),
          ],
          createdAt: DateTime(2026, 12, 1),
          updatedAt: DateTime(2026, 12, 1),
        );

        final setlistRepo = _InMemorySetlistRepo([setlistA, setlistB]);
        final songRepo = _InMemorySongRepo([baseSong]);
        final leaderUser = UserProfile(
          id: 'u_1',
          name: 'Alex Leader',
          email: 'alex@bansay.org',
          roles: {TeamRole.worshipLeader},
          profileImageUrl: _tinyPng,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _StubAuthNotifier(leaderUser)),
              allProfilesProvider.overrideWith((ref) => Future.value([leaderUser])),
              setlistRepositoryProvider.overrideWithValue(setlistRepo),
              songRepositoryProvider.overrideWithValue(songRepo),
              eventsStreamProvider.overrideWith((ref) => <Event>[]),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: const SetlistDetailPage(setlistId: 'setlist_a'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially untransposed: shows "Key G" without highlighted tune icon
        expect(find.text('Key G'), findsOneWidget);
        expect(find.byIcon(Icons.tune_rounded), findsNothing);

        // Open song from Setlist A
        await tester.tap(find.text('10,000 Reasons'));
        await tester.pumpAndSettle();

        expect(find.text('Key Transposer'), findsOneWidget);
        expect(find.text('Setlist Key • Original: G'), findsOneWidget);

        // Transpose up twice: G -> G# -> A (+2 semitones)
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();

        // Both Key Transposer display and transposed ChordPro chord show 'A', plus top Setlist Key pill
        expect(find.text('A'), findsWidgets);
        expect(find.text('Setlist Key: A'), findsOneWidget);
        expect(find.text('Original Key: G'), findsOneWidget);
        expect(find.text('Setlist Key • Shift: +2 semitone(s)'), findsOneWidget);

        // Verify persisted ONLY on setlist_a, NOT setlist_b, NOT Song Library
        expect(setlistRepo.saveCalls, greaterThanOrEqualTo(2));
        expect(
          setlistRepo.store['setlist_a']!.categories.first.songs.first.transposeOffset,
          2,
        );
        expect(
          setlistRepo.store['setlist_b']!.categories.first.songs.first.transposeOffset,
          0,
        );
        expect(songRepo.addCalls, 0);
        expect(songRepo.songs.first.transposeOffset, 0);
        expect(songRepo.songs.first.originalKey, 'G');

        // Navigate back to SetlistDetailPage -> badge updated to highlighted violet "Key A" (no icon)
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Key A'), findsOneWidget);
        expect(find.text('Key G'), findsNothing);
        expect(find.byIcon(Icons.tune_rounded), findsNothing);
        expect(
          tester.widget<Text>(find.text('Key A')).style?.color,
          const Color(0xFF7C3AED),
        );

        // Re-open song -> starts already transposed at A (+2); tap Reset -> restores Key G
        await tester.tap(find.text('10,000 Reasons'));
        await tester.pumpAndSettle();
        expect(find.text('Setlist Key • Shift: +2 semitone(s)'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.refresh_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Setlist Key • Original: G'), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Key G'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('Key G')).style?.color,
          AppTheme.primaryColor,
        );
        expect(
          setlistRepo.store['setlist_a']!.categories.first.songs.first.transposeOffset,
          0,
        );
      },
    );

    testWidgets(
      'tapping a song or key badge in SetlistBuilderScreen transposes and updates the builder badge live',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final setlistRepo = _InMemorySetlistRepo([]);
        final songRepo = _InMemorySongRepo([baseSong]);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              setlistRepositoryProvider.overrideWithValue(setlistRepo),
              songRepositoryProvider.overrideWithValue(songRepo),
              eventsStreamProvider.overrideWith((ref) => <Event>[]),
              filteredSongsProvider.overrideWith((ref) => Future.value([baseSong])),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              home: const SetlistBuilderScreen(eventId: 'builder_test_ev'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Add baseSong (Key G) to the first category
        await tester.tap(find.text('Add Song').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Add').first);
        await tester.pumpAndSettle();

        expect(find.text('Key G'), findsOneWidget);

        // Tap the Key G badge on the builder song row to open Key Transposer
        await tester.tap(find.text('Key G'));
        await tester.pumpAndSettle();

        expect(find.text('Key Transposer'), findsOneWidget);
        expect(find.text('Setlist Key • Original: G'), findsOneWidget);

        // Transpose up 2 semitones (G -> A)
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();

        // Pop back to SetlistBuilderScreen -> badge now shows highlighted Key A
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Key A'), findsOneWidget);
        expect(
          tester.widget<Text>(find.text('Key A')).style?.color,
          const Color(0xFF7C3AED),
        );
        expect(songRepo.songs.first.transposeOffset, 0);
      },
    );

    testWidgets(
      'works even inside a stale hot-reloaded GoRouter (Lilim Key C -> Key G updates setlist badge only)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        const lilim = Song(
          id: 'song_lilim',
          title: 'Lilim',
          artist: 'Victory Worship',
          originalKey: 'C',
          transposeOffset: 0,
          content: '{title: Lilim}\n[C]Panginoon, ang nais ko',
          isLocal: true,
        );

        final partySetlist = Setlist(
          id: 'setlist_party',
          eventId: 'ev_party',
          eventTitle: 'MBT CHRISTMAS PARTY',
          title: 'MBT CHRISTMAS PARTY Song List',
          categories: const [
            SetlistCategory(
              id: 'cat_fast',
              name: 'Fast Songs (Praise)',
              icon: '⚡',
              songs: [lilim],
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

        final setlistRepo = _InMemorySetlistRepo([partySetlist]);
        final songRepo = _InMemorySongRepo([lilim]);
        final leaderUser = UserProfile(
          id: 'u_1',
          name: 'Alex Leader',
          email: 'alex@bansay.org',
          roles: {TeamRole.worshipLeader},
          profileImageUrl: _tinyPng,
        );

        // Simulate a stale hot-reloaded GoRouter that only knows '/setlists/:id'
        // and an outdated '/songs/:songId' that ignores SongDetailRouteArgs.
        final staleRouter = GoRouter(
          initialLocation: '/setlists/setlist_party',
          routes: [
            GoRoute(
              path: '/setlists/:id',
              builder: (_, state) => SetlistDetailPage(
                setlistId: state.pathParameters['id']!,
              ),
            ),
            GoRoute(
              path: '/songs/:songId',
              builder: (_, state) => const Scaffold(
                body: Center(child: Text('STALE ROUTE SHOULD NOT BE HIT')),
              ),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authProvider.overrideWith(() => _StubAuthNotifier(leaderUser)),
              allProfilesProvider
                  .overrideWith((ref) => Future.value([leaderUser])),
              setlistRepositoryProvider.overrideWithValue(setlistRepo),
              songRepositoryProvider.overrideWithValue(songRepo),
              eventsStreamProvider.overrideWith((ref) => <Event>[]),
            ],
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              routerConfig: staleRouter,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Key C'), findsOneWidget);

        // Open Lilim -> bypasses stale GoRouter route and opens setlist-scoped Key Transposer
        await tester.tap(find.text('Lilim'));
        await tester.pumpAndSettle();
        expect(find.text('STALE ROUTE SHOULD NOT BE HIT'), findsNothing);
        expect(find.text('Setlist Key • Original: C'), findsOneWidget);

        // Transpose down 5 semitones: C -> G
        for (int i = 0; i < 5; i++) {
          await tester.tap(find.byIcon(Icons.remove_rounded));
          await tester.pumpAndSettle();
        }

        expect(find.text('Setlist Key: G'), findsOneWidget);
        expect(find.text('Original Key: C'), findsOneWidget);
        expect(find.text('Setlist Key • Shift: -5 semitone(s)'), findsOneWidget);

        // Pop back -> SetlistDetailPage badge updates to highlighted Key G; Song Library stays Key C
        await tester.tap(find.byIcon(Icons.arrow_back_rounded));
        await tester.pumpAndSettle();

        expect(find.text('Key G'), findsOneWidget);
        expect(find.text('Key C'), findsNothing);
        expect(find.byIcon(Icons.tune_rounded), findsNothing);
        expect(
          tester.widget<Text>(find.text('Key G')).style?.color,
          const Color(0xFF7C3AED),
        );
        expect(songRepo.songs.first.originalKey, 'C');
        expect(songRepo.songs.first.transposeOffset, 0);
      },
    );
  });
}
