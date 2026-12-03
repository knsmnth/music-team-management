import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:isar/isar.dart';
import '../../../../core/database/isar_service.dart';
import '../../../../core/utils/uuid_helper.dart';
import '../../domain/entities/song.dart';
import '../dummy_song_data.dart';
import '../models/song_collection.dart';
import 'local_song_data_source_interface.dart';

class LocalSongDataSourceImpl implements LocalSongDataSource {
  final Isar isar;

  LocalSongDataSourceImpl(this.isar);

  @override
  Future<List<Song>> getAllSongs() async {
    final collections = await isar.songCollections.where().findAll();
    return collections.map((c) => c.toDomain()).toList();
  }

  @override
  Future<List<Song>> searchSongs(String query, String category) async {
    final cleanQuery = query.trim().toLowerCase();
    final allSongs = await getAllSongs();

    return allSongs.where((song) {
      final matchesQuery = cleanQuery.isEmpty ||
          song.title.toLowerCase().contains(cleanQuery) ||
          song.artist.toLowerCase().contains(cleanQuery) ||
          (song.genre != null && song.genre!.toLowerCase().contains(cleanQuery));

      final matchesCategory = category == 'All' ||
          (song.genre != null && song.genre!.toLowerCase() == category.toLowerCase());

      return matchesQuery && matchesCategory;
    }).toList();
  }

  @override
  Future<void> addSong(Song song) async {
    await isar.writeTxn(() async {
      final existing = await _findMatchingCollection(song);
      if (existing != null) {
        existing
          ..remoteId = song.id
          ..title = song.title
          ..artist = song.artist
          ..originalKey = song.originalKey
          ..bpm = song.bpm
          ..timeSignature = song.timeSignature
          ..genre = song.genre
          ..content = song.content
          ..transposeOffset = song.transposeOffset
          ..ccliNumber = song.ccliNumber
          ..youtubeUrl = song.youtubeUrl
          ..pdfUrl = song.pdfUrl
          ..thumbnailUrl = song.thumbnailUrl
          ..createdAt = song.createdAt
          ..updatedAt = song.updatedAt;
        await isar.songCollections.put(existing);
      } else {
        await isar.songCollections.put(SongCollection.fromDomain(song));
      }
    });
  }

  Future<SongCollection?> _findMatchingCollection(Song song) async {
    final all = await isar.songCollections.where().findAll();
    final normalizedTitle = song.title.toLowerCase().trim();
    final deterministicId = song.id.startsWith('custom_')
        ? UuidHelper.deterministicUuid(song.id)
        : null;

    for (final c in all) {
      if (c.remoteId == song.id ||
          c.isarId.toString() == song.id ||
          (deterministicId != null && c.remoteId == deterministicId)) {
        return c;
      }
    }
    for (final c in all) {
      if (c.title.toLowerCase().trim() == normalizedTitle) {
        return c;
      }
    }
    return null;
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

LocalSongDataSource createLocalSongDataSourceFromRef(Ref ref) {
  final isar = ref.watch(isarProvider);
  return LocalSongDataSourceImpl(isar);
}

Future<LocalSongDataSource> initNativeLocalSongDataSource() async {
  final isar = await IsarService.init();
  return LocalSongDataSourceImpl(isar);
}
