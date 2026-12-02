import '../../../../core/utils/uuid_helper.dart';
import '../../domain/entities/song.dart';

class SongModel extends Song {
  const SongModel({
    required super.id,
    required super.title,
    required super.artist,
    super.originalKey,
    super.bpm,
    super.timeSignature,
    super.genre,
    required super.content,
    super.transposeOffset,
    super.ccliNumber,
    super.youtubeUrl,
    super.pdfUrl,
    super.thumbnailUrl,
    super.createdAt,
    super.updatedAt,
    super.isLocal,
  });

  /// Factory constructor to parse JSON data from Supabase or REST APIs
  factory SongModel.fromJson(Map<String, dynamic> json) {
    return SongModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      artist: json['artist'] as String? ?? '',
      originalKey: (json['original_key'] ?? json['originalKey'] ?? json['defaultKey'] ?? 'C') as String,
      bpm: json['bpm'] is int ? json['bpm'] as int : int.tryParse(json['bpm']?.toString() ?? ''),
      timeSignature: (json['time_signature'] ?? json['timeSignature'] ?? '4/4') as String,
      genre: json['genre'] as String? ?? (json['themes'] is List && (json['themes'] as List).isNotEmpty ? (json['themes'] as List).first.toString() : null),
      content: (json['content'] ?? json['lyricsWithChords'] ?? json['lyrics'] ?? '') as String,
      transposeOffset: (json['transpose_offset'] ?? json['transposeOffset'] ?? 0) as int,
      ccliNumber: json['ccli_number']?.toString() ?? json['ccliNumber']?.toString(),
      youtubeUrl: json['youtube_url'] as String? ?? json['youtubeUrl'] as String?,
      pdfUrl: json['pdf_url'] as String? ?? json['pdfUrl'] as String?,
      thumbnailUrl: json['thumbnail_url'] as String? ?? json['thumbnailUrl'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : (json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now() : DateTime.now()),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : (json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) ?? DateTime.now() : DateTime.now()),
      isLocal: json['isLocal'] as bool? ?? false,
    );
  }

  /// Converts model to Supabase table column mapping
  Map<String, dynamic> toSupabaseJson() {
    final map = <String, dynamic>{
      'title': title,
      'artist': artist,
      'original_key': originalKey,
      'bpm': bpm,
      'time_signature': timeSignature,
      'genre': genre,
      'content': content,
      'transpose_offset': transposeOffset,
      'ccli_number': ccliNumber,
      'thumbnail_url': thumbnailUrl,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (UuidHelper.isValidUuid(id)) {
      map['id'] = id;
    } else if (id.startsWith('custom_')) {
      map['id'] = UuidHelper.deterministicUuid(id);
    }
    return map;
  }

  /// Converts the model back into a generic JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'artist': artist,
      'originalKey': originalKey,
      'bpm': bpm,
      'timeSignature': timeSignature,
      'genre': genre,
      'content': content,
      'transposeOffset': transposeOffset,
      'ccliNumber': ccliNumber,
      'youtubeUrl': youtubeUrl,
      'pdfUrl': pdfUrl,
      'thumbnailUrl': thumbnailUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isLocal': isLocal,
    };
  }

  /// Creates a model from a domain entity
  factory SongModel.fromEntity(Song entity) {
    return SongModel(
      id: entity.id,
      title: entity.title,
      artist: entity.artist,
      originalKey: entity.originalKey,
      bpm: entity.bpm,
      timeSignature: entity.timeSignature,
      genre: entity.genre,
      content: entity.content,
      transposeOffset: entity.transposeOffset,
      ccliNumber: entity.ccliNumber,
      youtubeUrl: entity.youtubeUrl,
      pdfUrl: entity.pdfUrl,
      thumbnailUrl: entity.thumbnailUrl,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
      isLocal: entity.isLocal,
    );
  }
}
