import 'package:flutter/foundation.dart';

@immutable
class Song {
  final String id;
  final String title;
  final String artist;
  final String defaultKey;
  final String lyricsWithChords;
  final Set<String> themes; // e.g., 'Worship', 'Praise', 'Grace'
  final String? youtubeUrl;
  final String? pdfUrl;
  final String? thumbnailUrl;
  final DateTime updatedAt;
  final bool isLocal;

  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.defaultKey,
    required this.lyricsWithChords,
    required this.themes,
    this.youtubeUrl,
    this.pdfUrl,
    this.thumbnailUrl,
    required this.updatedAt,
    this.isLocal = true,
  });

  bool get hasChords => lyricsWithChords.trim().isNotEmpty;

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? defaultKey,
    String? lyricsWithChords,
    Set<String>? themes,
    String? youtubeUrl,
    String? pdfUrl,
    String? thumbnailUrl,
    DateTime? updatedAt,
    bool? isLocal,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      defaultKey: defaultKey ?? this.defaultKey,
      lyricsWithChords: lyricsWithChords ?? this.lyricsWithChords,
      themes: themes ?? this.themes,
      youtubeUrl: youtubeUrl ?? this.youtubeUrl,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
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
          defaultKey == other.defaultKey &&
          lyricsWithChords == other.lyricsWithChords &&
          setEquals(themes, other.themes) &&
          youtubeUrl == other.youtubeUrl &&
          pdfUrl == other.pdfUrl &&
          thumbnailUrl == other.thumbnailUrl &&
          updatedAt == other.updatedAt &&
          isLocal == other.isLocal;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      artist.hashCode ^
      defaultKey.hashCode ^
      lyricsWithChords.hashCode ^
      themes.hashCode ^
      youtubeUrl.hashCode ^
      pdfUrl.hashCode ^
      thumbnailUrl.hashCode ^
      updatedAt.hashCode ^
      isLocal.hashCode;

  @override
  String toString() {
    return 'Song(id: $id, title: $title, artist: $artist, defaultKey: $defaultKey, themes: $themes, isLocal: $isLocal)';
  }
}
