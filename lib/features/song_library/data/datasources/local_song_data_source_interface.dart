import '../../domain/entities/song.dart';

abstract class LocalSongDataSource {
  Future<List<Song>> getAllSongs();
  Future<List<Song>> searchSongs(String query, String category);
  Future<void> addSong(Song song);
  Future<void> deleteSong(String id);
  Future<void> deleteSongByTitleAndArtist(String title, String artist);
  Future<void> seedDummyData();
}
