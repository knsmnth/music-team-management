import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../../core/database/isar_service.dart';
import '../models/song_collection.dart';
import '../dummy_song_data.dart';

abstract class LocalSongDataSource {
  Future<List<SongCollection>> getAllSongs();
  Future<List<SongCollection>> searchSongs(String query, String category);
  Future<void> addSong(SongCollection song);
  Future<void> deleteSong(String id);
  Future<void> deleteSongByTitleAndArtist(String title, String artist);
  Future<void> seedDummyData();
}

class LocalSongDataSourceImpl implements LocalSongDataSource {
  final Isar isar;

  LocalSongDataSourceImpl(this.isar);

  @override
  Future<List<SongCollection>> getAllSongs() async {
    return await isar.songCollections.where().findAll();
  }

  @override
  Future<List<SongCollection>> searchSongs(String query, String category) async {
    final cleanQuery = query.trim().toLowerCase();
    final allSongs = await getAllSongs();

    return allSongs.where((song) {
      final matchesQuery = cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          (song.genre != null && song.genre!.toLowerCase().contains(cleanQuery));

      final matchesCategory =
          category == 'All' || (song.genre != null && song.genre!.toLowerCase() == category.toLowerCase());

      return matchesQuery && matchesCategory;
    }).toList();
  }

  @override
  Future<void> addSong(SongCollection song) async {
    await isar.writeTxn(() async {
      await isar.songCollections.put(song);
    });
  }

  @override
  Future<void> deleteSong(String id) async {
    await isar.writeTxn(() async {
      final parsedId = int.tryParse(id);
      if (parsedId != null) {
        await isar.songCollections.delete(parsedId);
      }
      final matching = await isar.songCollections.filter().remoteIdEqualTo(id).findAll();
      for (final s in matching) {
        await isar.songCollections.delete(s.isarId);
      }
    });
  }

  @override
  Future<void> deleteSongByTitleAndArtist(String title, String artist) async {
    await isar.writeTxn(() async {
      final matching = await isar.songCollections
          .filter()
          .titleEqualTo(title, caseSensitive: false)
          .and()
          .artistEqualTo(artist, caseSensitive: false)
          .findAll();
      for (final s in matching) {
        await isar.songCollections.delete(s.isarId);
      }
    });
  }

  @override
  Future<void> seedDummyData() async {
    final count = await isar.songCollections.count();
    if (count == 0) {
      await isar.writeTxn(() async {
        final collections = DummySongData.songList
            .map((song) => SongCollection.fromDomain(song))
            .toList();
        await isar.songCollections.putAll(collections);
      });
    }
  }
}

final localSongDataSourceProvider = Provider<LocalSongDataSource>((ref) {
  final isar = ref.watch(isarProvider);
  return LocalSongDataSourceImpl(isar);
});
