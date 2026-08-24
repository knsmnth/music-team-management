import 'package:isar/isar.dart';
import '../../domain/entities/song.dart';

part 'song_collection.g.dart';

@collection
class SongCollection {
  Id isarId = Isar.autoIncrement;

  @Index(type: IndexType.value, caseSensitive: false)
  String remoteId = '';

  @Index(type: IndexType.value, caseSensitive: false)
  late String title;

  @Index(type: IndexType.value, caseSensitive: false)
  late String artist;

  late String originalKey;
  int? bpm;
  String timeSignature = '4/4';
  String? genre;
  late String content;
  int transposeOffset = 0;
  String? ccliNumber;
  String? youtubeUrl;
  String? pdfUrl;
  String? thumbnailUrl;
  DateTime? createdAt;
  DateTime? updatedAt;

  Song toDomain() {
    return Song(
      id: remoteId.isNotEmpty ? remoteId : isarId.toString(),
      title: title,
      artist: artist,
      originalKey: originalKey,
      bpm: bpm,
      timeSignature: timeSignature,
      genre: genre,
      content: content,
      transposeOffset: transposeOffset,
      ccliNumber: ccliNumber,
      youtubeUrl: youtubeUrl,
      pdfUrl: pdfUrl,
      thumbnailUrl: thumbnailUrl,
      createdAt: createdAt ?? DateTime.now(),
      updatedAt: updatedAt ?? DateTime.now(),
      isLocal: true,
    );
  }

  static SongCollection fromDomain(Song song) {
    final collection = SongCollection()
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

    final parsedIsarId = int.tryParse(song.id);
    if (parsedIsarId != null && parsedIsarId > 0) {
      collection.isarId = parsedIsarId;
    }
    return collection;
  }
}
