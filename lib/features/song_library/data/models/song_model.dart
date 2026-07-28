import '../../domain/entities/song.dart';

class SongModel extends Song {
  const SongModel({
    required super.id,
    required super.title,
    required super.artist,
    required super.defaultKey,
    required super.lyricsWithChords,
    required super.themes,
    super.youtubeUrl,
    super.pdfUrl,
    super.thumbnailUrl,
    required super.updatedAt,
  });

  /// Factory constructor to parse JSON data.
  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      defaultKey: json['defaultKey'] as String? ?? 'C',
      lyricsWithChords: json['lyricsWithChords'] as String? ?? '',
      themes: (json['themes'] as List<dynamic>?)?.map((e) => e as String).toSet() ?? {},
      youtubeUrl: json['youtubeUrl'] as String?,
      pdfUrl: json['pdfUrl'] as String?,
      thumbnailUrl: json['thumbnailUrl'] as String?,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
    );
  }

  /// Converts the model back into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'defaultKey': defaultKey,
      'lyricsWithChords': lyricsWithChords,
      'themes': themes.toList(),
      'youtubeUrl': youtubeUrl,
      'pdfUrl': pdfUrl,
      'thumbnailUrl': thumbnailUrl,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  /// Creates a model from a domain entity.
  factory SongModel.fromEntity(Song entity) {
    return SongModel(
      id: entity.id,
      title: entity.title,
      artist: entity.artist,
      defaultKey: entity.defaultKey,
      lyricsWithChords: entity.lyricsWithChords,
      themes: entity.themes,
      youtubeUrl: entity.youtubeUrl,
      pdfUrl: entity.pdfUrl,
      thumbnailUrl: entity.thumbnailUrl,
      updatedAt: entity.updatedAt,
    );
  }
}
