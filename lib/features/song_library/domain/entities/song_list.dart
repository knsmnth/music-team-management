import 'package:flutter/foundation.dart';
import 'song.dart';

@immutable
class SongList {
  final String id;
  final String title;
  final DateTime date;
  final int songCount;
  final String status; // 'Ready' or 'Pending'
  final String? coverImageUrl;
  final List<Song> songs;

  const SongList({
    required this.id,
    required this.title,
    required this.date,
    required this.songCount,
    required this.status,
    this.coverImageUrl,
    this.songs = const [],
  });

  SongList copyWith({
    String? id,
    String? title,
    DateTime? date,
    int? songCount,
    String? status,
    String? coverImageUrl,
    List<Song>? songs,
  }) {
    return SongList(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      songCount: songCount ?? this.songCount,
      status: status ?? this.status,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      songs: songs ?? this.songs,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SongList &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          date == other.date &&
          songCount == other.songCount &&
          status == other.status &&
          coverImageUrl == other.coverImageUrl &&
          listEquals(songs, other.songs);

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      date.hashCode ^
      songCount.hashCode ^
      status.hashCode ^
      coverImageUrl.hashCode ^
      songs.hashCode;

  @override
  String toString() {
    return 'SongList(id: $id, title: $title, date: $date, songCount: $songCount, status: $status)';
  }
}
