import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/song_library/data/datasources/local_song_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/music_metadata_remote_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/supabase_song_data_source.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';
import 'package:worship_management/features/song_library/domain/services/song_artwork_helper.dart';
import 'package:worship_management/features/song_library/domain/services/song_youtube_helper.dart';

class _InMemoryLocalSongDataSource implements LocalSongDataSource {
  final List<Song> _songs;
  _InMemoryLocalSongDataSource([List<Song>? initial])
      : _songs = List<Song>.from(initial ?? []);

  @override
  Future<void> addSong(Song song) async {
    _songs.removeWhere((s) => s.id == song.id);
    _songs.add(song);
  }

  @override
  Future<void> deleteSong(String id) async {
    _songs.removeWhere((s) => s.id == id);
  }

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {
    _songs.removeWhere(
      (s) =>
          s.title.toLowerCase() == title.toLowerCase() &&
          s.artist.toLowerCase() == artist.toLowerCase(),
    );
  }

  @override
  Future<List<Song>> getAllSongs() async => List<Song>.from(_songs);

  @override
  Future<List<Song>> searchSongs(String query, String category) async =>
      getAllSongs();

  @override
  Future<void> seedDummyData() async {}
}

class _FakeMusicMetadataRemoteDataSource
    implements MusicMetadataRemoteDataSource {
  @override
  Future<SongModel?> fetchSongDetails(String title, String artist) async => null;

  @override
  Map<String, int> getCuratedLanguageCounts({String query = ''}) => {};

  @override
  Future<List<SongModel>> searchOnlineSongs(
    String query, {
    int page = 1,
    int limit = 20,
    String? startsWith,
    String? language,
  }) async =>
      [];
}

class _FakeSupabaseSongDataSource implements SupabaseSongDataSource {
  List<SongModel> remoteSongs;
  _FakeSupabaseSongDataSource(this.remoteSongs);

  @override
  Future<void> deleteSong(String id) async {
    remoteSongs.removeWhere((s) => s.id == id);
  }

  @override
  Future<List<SongModel>> getSongs() async => List<SongModel>.from(remoteSongs);

  @override
  Future<SongModel> saveSong(SongModel song) async => song;
}

void main() {
  group('YouTube Thumbnail Priority (SongArtworkHelper)', () {
    test('YouTube thumbnail auto-replaces custom cover photo when YouTube link exists', () {
      const songWithCustomAndYoutube = Song(
        id: '1',
        title: 'Way Maker',
        artist: 'Sinach',
        thumbnailUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
        youtubeUrl: 'https://www.youtube.com/watch?v=29IxnsqOkmQ',
        content: '[C]Way maker',
      );

      final resolved = SongArtworkHelper.resolveCoverUrl(songWithCustomAndYoutube);
      expect(resolved, 'https://img.youtube.com/vi/29IxnsqOkmQ/hqdefault.jpg');
    });

    test('YouTube thumbnail is extracted from {youtube: ...} directive when youtubeUrl is null', () {
      const songWithDirective = Song(
        id: '2',
        title: 'Goodness of God',
        artist: 'Bethel',
        thumbnailUrl: 'https://example.com/custom.jpg',
        content: '{youtube: https://youtu.be/n0FBb6hnwTo | Live}\n[G]I love You Lord',
      );

      final resolved = SongArtworkHelper.resolveCoverUrl(songWithDirective);
      expect(resolved, 'https://img.youtube.com/vi/n0FBb6hnwTo/hqdefault.jpg');
    });

    test('Falls back to custom cover or curated preset when YouTube link is removed', () {
      const songWithCustomOnly = Song(
        id: '3',
        title: 'Custom Song',
        artist: 'Artist',
        thumbnailUrl: 'https://example.com/custom-cover.jpg',
        content: '[C]Lyrics',
      );
      expect(
        SongArtworkHelper.resolveCoverUrl(songWithCustomOnly),
        'https://example.com/custom-cover.jpg',
      );

      const songWithOldYtThumbOnly = Song(
        id: '4',
        title: 'Removed YT Song',
        artist: 'Artist',
        thumbnailUrl: 'https://img.youtube.com/vi/29IxnsqOkmQ/hqdefault.jpg',
        content: '[C]Lyrics',
      );
      final fallback = SongArtworkHelper.resolveCoverUrl(songWithOldYtThumbOnly);
      expect(fallback.contains('img.youtube.com'), isFalse);
    });
  });

  group('YouTube Link Text Stripping (SongYoutubeHelper)', () {
    test('extractAndStripRawYoutubeUrls removes directives and raw YouTube URLs from lyrics', () {
      const rawContent = '''{youtube: https://www.youtube.com/watch?v=29IxnsqOkmQ | Official}
[Verse 1]
[C]You are here, moving in our midst
https://youtu.be/n0FBb6hnwTo
[G]I worship You''';

      final result = SongYoutubeHelper.extractAndStripRawYoutubeUrls(
        rawContent,
        fallbackTitle: 'Way Maker',
      );

      expect(result.cleanedContent, isNot(contains('youtube.com')));
      expect(result.cleanedContent, isNot(contains('youtu.be')));
      expect(result.cleanedContent, isNot(contains('{youtube:')));
      expect(result.cleanedContent, contains('[C]You are here'));
      expect(result.cleanedContent, contains('[G]I worship You'));
      expect(result.extractedLinks.length, 1);
      expect(result.extractedLinks.first.videoId, 'n0FBb6hnwTo');
    });
  });

  group('Role-Based Song Permissions (UserProfile)', () {
    test('only Admin and Music Director can add, edit, and delete songs', () {
      const admin = UserProfile(
        id: '1',
        name: 'Admin User',
        email: 'admin@church.org',
        roles: {},
      );
      final md = UserProfile(
        id: '2',
        name: 'MD User',
        email: 'md@church.org',
        roles: {TeamRole.musicDirector},
      );
      final worshipLeader = UserProfile(
        id: '3',
        name: 'WL User',
        email: 'wl@church.org',
        roles: {TeamRole.worshipLeader},
      );
      final singer = UserProfile(
        id: '4',
        name: 'Singer User',
        email: 'singer@church.org',
        roles: {TeamRole.singer},
      );

      expect(admin.canAddSongs, isTrue);
      expect(admin.canEditSongs, isTrue);
      expect(admin.canDeleteSongs, isTrue);

      expect(md.canAddSongs, isTrue);
      expect(md.canEditSongs, isTrue);
      expect(md.canDeleteSongs, isTrue);

      expect(worshipLeader.canAddSongs, isFalse);
      expect(worshipLeader.canEditSongs, isFalse);
      expect(worshipLeader.canDeleteSongs, isFalse);

      expect(singer.canAddSongs, isFalse);
      expect(singer.canEditSongs, isFalse);
      expect(singer.canDeleteSongs, isFalse);
    });
  });

  group('Cross-Device Delete Sync (SongRepositoryImpl)', () {
    test('getAllSongs removes locally cached synced songs deleted on remote', () async {
      const keptId = '11111111-2222-4333-8444-555555555555';
      const deletedRemotelyId = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

      final localDs = _InMemoryLocalSongDataSource([
        const Song(
          id: keptId,
          title: 'Kept Song',
          artist: 'Artist A',
          content: '[C]Kept',
          isLocal: true,
        ),
        const Song(
          id: deletedRemotelyId,
          title: 'Deleted On Other Device',
          artist: 'Artist B',
          content: '[G]Deleted',
          isLocal: true,
        ),
      ]);

      final remoteDs = _FakeSupabaseSongDataSource([
        const SongModel(
          id: keptId,
          title: 'Kept Song',
          artist: 'Artist A',
          content: '[C]Kept',
        ),
      ]);

      final repo = SongRepositoryImpl(
        localDataSource: localDs,
        musicMetadataRemoteDataSource: _FakeMusicMetadataRemoteDataSource(),
        supabaseDataSource: remoteDs,
      );

      final syncedSongs = await repo.getAllSongs();
      expect(syncedSongs.map((s) => s.id).toList(), [keptId]);

      final cachedAfter = await localDs.getAllSongs();
      expect(cachedAfter.map((s) => s.id).toList(), [keptId]);
    });
  });
}
