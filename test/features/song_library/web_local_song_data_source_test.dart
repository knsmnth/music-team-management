import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worship_management/features/song_library/data/datasources/web_local_song_data_source.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WebLocalSongDataSourceImpl', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('seedDummyData populates starter songs only when empty', () async {
      final ds = await WebLocalSongDataSourceImpl.init();
      expect(await ds.getAllSongs(), isEmpty);

      await ds.seedDummyData();
      final seeded = await ds.getAllSongs();
      expect(seeded, isNotEmpty);

      final initialCount = seeded.length;
      await ds.seedDummyData();
      expect((await ds.getAllSongs()).length, initialCount);
    });

    test('addSong, searchSongs, update, and deleteSong persist cleanly', () async {
      final ds = await WebLocalSongDataSourceImpl.init();

      final created = Song(
        id: 'custom_101',
        title: 'Great Are You Lord',
        artist: 'All Sons & Daughters',
        originalKey: 'G',
        genre: 'Worship',
        content: '[G]You give life',
        updatedAt: DateTime(2026, 8, 1),
      );

      await ds.addSong(created);
      final all = await ds.getAllSongs();
      expect(all, hasLength(1));
      expect(all.first.title, 'Great Are You Lord');

      final searchMatches = await ds.searchSongs('great', 'Worship');
      expect(searchMatches, hasLength(1));
      expect(await ds.searchSongs('great', 'Rock'), isEmpty);

      await ds.addSong(all.first.copyWith(originalKey: 'A'));
      final afterUpdate = await ds.getAllSongs();
      expect(afterUpdate, hasLength(1));
      expect(afterUpdate.first.originalKey, 'A');

      await ds.deleteSong('custom_101');
      expect(await ds.getAllSongs(), isEmpty);
    });
  });
}
