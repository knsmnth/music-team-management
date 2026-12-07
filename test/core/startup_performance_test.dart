import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/config/supabase_config.dart';
import 'package:worship_management/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:worship_management/features/auth/domain/entities/auth_registration_result.dart';
import 'package:worship_management/features/auth/domain/entities/auth_session_event.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/auth/domain/repositories/auth_repository.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/song_library/data/datasources/local_song_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/music_metadata_remote_data_source.dart';
import 'package:worship_management/features/song_library/data/datasources/supabase_song_data_source.dart';
import 'package:worship_management/features/song_library/data/dummy_song_data.dart';
import 'package:worship_management/features/song_library/data/models/song_model.dart';
import 'package:worship_management/features/song_library/data/repositories/song_repository_impl.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

class _FakeLocalSongDataSource implements LocalSongDataSource {
  int seedCalls = 0;
  final List<Song> songs = [
    DummySongData.songList.first,
  ];

  @override
  Future<void> seedDummyData() async {
    seedCalls++;
  }

  @override
  Future<List<Song>> getAllSongs() async => songs;

  @override
  Future<void> addSong(Song song) async {
    songs.add(song);
  }

  @override
  Future<void> deleteSong(String id) async {}

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {}

  @override
  Future<List<Song>> searchSongs(String query, String category) async => songs;
}

class _FakeMusicMetadataRemoteDataSource implements MusicMetadataRemoteDataSource {
  @override
  Future<SongModel?> fetchSongDetails(String title, String artist) async => null;

  @override
  Map<String, int> getCuratedLanguageCounts({String query = ''}) => const {
        'All': 0,
        'Tagalog': 0,
        'Bisaya': 0,
        'English': 0,
      };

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

class _HangingSupabaseSongDataSource implements SupabaseSongDataSource {
  int getSongsCalls = 0;
  int saveSongCalls = 0;

  @override
  Future<List<SongModel>> getSongs() {
    getSongsCalls++;
    return Completer<List<SongModel>>().future;
  }

  @override
  Future<SongModel> saveSong(SongModel song) {
    saveSongCalls++;
    return Completer<SongModel>().future;
  }

  @override
  Future<void> deleteSong(String id) async {}
}

class _HangingAuthRepository implements AuthRepository {
  int getCurrentUserCalls = 0;

  @override
  Stream<AuthSessionEvent> get authEvents => const Stream.empty();

  @override
  Future<UserProfile?> getCurrentUser() {
    getCurrentUserCalls++;
    return Completer<UserProfile?>().future;
  }

  @override
  Future<UserProfile> login({required String email, required String password}) async {
    throw UnimplementedError();
  }

  @override
  Future<void> sendPasswordResetEmail({required String email, String? redirectTo}) async {}

  @override
  Future<UserProfile> updatePassword({required String newPassword}) async {
    throw UnimplementedError();
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> verifyAuthTokenHash({required String tokenHash, required String type}) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Startup performance and offline resilience', () {
    test('seedDummyData only seeds local Isar and never touches Supabase', () async {
      final local = _FakeLocalSongDataSource();
      final remote = _HangingSupabaseSongDataSource();
      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _FakeMusicMetadataRemoteDataSource(),
        supabaseDataSource: remote,
      );

      await repo.seedDummyData();

      expect(local.seedCalls, equals(1));
      expect(remote.getSongsCalls, equals(0));
      expect(remote.saveSongCalls, equals(0));
    });

    testWidgets('getAllSongs returns local songs promptly when Supabase hangs', (tester) async {
      final local = _FakeLocalSongDataSource();
      final remote = _HangingSupabaseSongDataSource();
      final repo = SongRepositoryImpl(
        localDataSource: local,
        musicMetadataRemoteDataSource: _FakeMusicMetadataRemoteDataSource(),
        supabaseDataSource: remote,
      );

      final resultFuture = repo.getAllSongs();
      await tester.pump(SupabaseConfig.requestTimeout + const Duration(milliseconds: 50));
      final songs = await resultFuture;

      expect(remote.getSongsCalls, equals(1));
      expect(songs, hasLength(1));
      expect(songs.first.title, equals(DummySongData.songList.first.title));
    });

    test('AuthNotifier exposes preloaded cached user synchronously on first read', () {
      final cachedUser = UserProfile(
        id: 'cached_user_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final container = ProviderContainer(
        overrides: [
          initialCachedUserProvider.overrideWithValue(cachedUser),
          authRepositoryProvider.overrideWithValue(_HangingAuthRepository()),
        ],
      );
      addTearDown(container.dispose);

      final initialState = container.read(authProvider);
      expect(initialState, equals(cachedUser));
    });

    testWidgets('AuthNotifier keeps preloaded user and guards logout when remote check hangs', (tester) async {
      final cachedUser = UserProfile(
        id: 'cached_user_1',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector},
      );
      final authRepo = _HangingAuthRepository();
      final container = ProviderContainer(
        overrides: [
          initialCachedUserProvider.overrideWithValue(cachedUser),
          authRepositoryProvider.overrideWithValue(authRepo),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(authProvider), equals(cachedUser));

      await tester.runAsync(() => container.read(authProvider.notifier).logout());
      expect(container.read(authProvider), isNull);

      await tester.pump(SupabaseConfig.requestTimeout + const Duration(milliseconds: 50));
      expect(authRepo.getCurrentUserCalls, equals(1));
      expect(container.read(authProvider), isNull);
    });
  });
}
