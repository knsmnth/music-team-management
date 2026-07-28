import 'package:isar/isar.dart';
import '../../domain/entities/song.dart';

part 'song_collection.g.dart';

@collection
class SongCollection {
  Id id = Isar.autoIncrement;

  @Index(type: IndexType.value, caseSensitive: false)
  late String title;

  @Index(type: IndexType.value, caseSensitive: false)
  late String artist;

  late String defaultKey;
  String? thumbnailUrl;
  bool hasChords = false;
  String? lyrics;
  String? chords;
  List<String> themes = [];
  DateTime? updatedAt;

  Song toDomain() {
    return Song(
      id: id.toString(),
      title: title,
      artist: artist,
      defaultKey: defaultKey,
      lyricsWithChords: chords ?? lyrics ?? '',
      themes: themes.toSet(),
      thumbnailUrl: thumbnailUrl,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  static SongCollection fromDomain(Song song) {
    return SongCollection()
      ..title = song.title
      ..artist = song.artist
      ..defaultKey = song.defaultKey
      ..thumbnailUrl = song.thumbnailUrl
      ..hasChords = song.hasChords
      ..chords = song.lyricsWithChords
      ..lyrics = song.lyricsWithChords
      ..themes = song.themes.toList()
      ..updatedAt = song.updatedAt;
  }
}
