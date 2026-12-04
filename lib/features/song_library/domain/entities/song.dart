import 'package:flutter/foundation.dart';

@immutable
class Song {
  final String id;
  final String title;
  final String artist;
  final String originalKey;
  final int? bpm;
  final String timeSignature;
  final String? genre;
  final String content; // ChordPro format containing lyrics & [Chords]
  final int transposeOffset; // Semitone shift (-11 to +11)
  final String? ccliNumber;
  final String? youtubeUrl;
  final String? pdfUrl;
  final String? thumbnailUrl;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool isLocal;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    this.originalKey = 'C',
    this.bpm,
    this.timeSignature = '4/4',
    this.genre,
    required this.content,
    this.transposeOffset = 0,
    this.ccliNumber,
    this.youtubeUrl,
    this.pdfUrl,
    this.thumbnailUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.isLocal = true,
  })  : createdAt = createdAt ?? (updatedAt ?? const _DefaultDateTime()),
        updatedAt = updatedAt ?? (createdAt ?? const _DefaultDateTime());

  // Backward compatibility getters
  String get defaultKey => originalKey;
  String get lyricsWithChords => content;
  bool get hasChords => content.contains('[') && content.contains(']');
  Set<String> get themes => {
        if (genre != null && genre!.trim().isNotEmpty) genre!,
      };

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? originalKey,
    int? bpm,
    String? timeSignature,
    String? genre,
    String? content,
    int? transposeOffset,
    String? ccliNumber,
    String? youtubeUrl,
    bool clearYoutubeUrl = false,
    String? pdfUrl,
    String? thumbnailUrl,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isLocal,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      originalKey: originalKey ?? this.originalKey,
      bpm: bpm ?? this.bpm,
      timeSignature: timeSignature ?? this.timeSignature,
      genre: genre ?? this.genre,
      content: content ?? this.content,
      transposeOffset: transposeOffset ?? this.transposeOffset,
      ccliNumber: ccliNumber ?? this.ccliNumber,
      youtubeUrl: clearYoutubeUrl ? null : (youtubeUrl ?? this.youtubeUrl),
      pdfUrl: pdfUrl ?? this.pdfUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isLocal: isLocal ?? this.isLocal,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          artist == other.artist &&
          originalKey == other.originalKey &&
          bpm == other.bpm &&
          timeSignature == other.timeSignature &&
          genre == other.genre &&
          content == other.content &&
          transposeOffset == other.transposeOffset &&
          ccliNumber == other.ccliNumber &&
          youtubeUrl == other.youtubeUrl &&
          pdfUrl == other.pdfUrl &&
          thumbnailUrl == other.thumbnailUrl &&
          isLocal == other.isLocal;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      artist.hashCode ^
      originalKey.hashCode ^
      (bpm?.hashCode ?? 0) ^
      timeSignature.hashCode ^
      (genre?.hashCode ?? 0) ^
      content.hashCode ^
      transposeOffset.hashCode ^
      (ccliNumber?.hashCode ?? 0) ^
      (youtubeUrl?.hashCode ?? 0) ^
      (pdfUrl?.hashCode ?? 0) ^
      (thumbnailUrl?.hashCode ?? 0) ^
      isLocal.hashCode;

  @override
  String toString() {
    return 'Song(id: $id, title: $title, artist: $artist, originalKey: $originalKey, genre: $genre, isLocal: $isLocal)';
  }
}

class _DefaultDateTime implements DateTime {
  const _DefaultDateTime();

  DateTime get _now => DateTime.now();

  @override
  DateTime add(Duration duration) => _now.add(duration);
  @override
  DateTime subtract(Duration duration) => _now.subtract(duration);
  @override
  Duration difference(DateTime other) => _now.difference(other);
  @override
  int compareTo(DateTime other) => _now.compareTo(other);
  @override
  bool isAfter(DateTime other) => _now.isAfter(other);
  @override
  bool isBefore(DateTime other) => _now.isBefore(other);
  @override
  bool isAtSameMomentAs(DateTime other) => _now.isAtSameMomentAs(other);
  @override
  String toIso8601String() => _now.toIso8601String();
  @override
  DateTime toLocal() => _now.toLocal();
  @override
  DateTime toUtc() => _now.toUtc();
  @override
  int get millisecondsSinceEpoch => _now.millisecondsSinceEpoch;
  @override
  int get microsecondsSinceEpoch => _now.microsecondsSinceEpoch;
  @override
  String get timeZoneName => _now.timeZoneName;
  @override
  Duration get timeZoneOffset => _now.timeZoneOffset;
  @override
  int get year => _now.year;
  @override
  int get month => _now.month;
  @override
  int get day => _now.day;
  @override
  int get hour => _now.hour;
  @override
  int get minute => _now.minute;
  @override
  int get second => _now.second;
  @override
  int get millisecond => _now.millisecond;
  @override
  int get microsecond => _now.microsecond;
  @override
  int get weekday => _now.weekday;
  @override
  bool get isUtc => false;
}
