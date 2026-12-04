import 'package:flutter/foundation.dart';
import '../../../song_library/data/models/song_model.dart';
import '../../../song_library/domain/entities/song.dart';

@immutable
class SetlistVideoAttachment {
  final String id;
  final String url;
  final String title;
  final String? thumbnailUrl;
  final String? videoId;
  final String? songId;
  final String? songTitle;
  final String? addedBy;
  final DateTime createdAt;

  const SetlistVideoAttachment({
    required this.id,
    required this.url,
    required this.title,
    this.thumbnailUrl,
    this.videoId,
    this.songId,
    this.songTitle,
    this.addedBy,
    required this.createdAt,
  });

  SetlistVideoAttachment copyWith({
    String? id,
    String? url,
    String? title,
    String? thumbnailUrl,
    String? videoId,
    String? songId,
    String? songTitle,
    String? addedBy,
    DateTime? createdAt,
  }) {
    return SetlistVideoAttachment(
      id: id ?? this.id,
      url: url ?? this.url,
      title: title ?? this.title,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      videoId: videoId ?? this.videoId,
      songId: songId ?? this.songId,
      songTitle: songTitle ?? this.songTitle,
      addedBy: addedBy ?? this.addedBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'url': url,
      'title': title,
      'thumbnail_url': thumbnailUrl,
      'video_id': videoId,
      'song_id': songId,
      'song_title': songTitle,
      'added_by': addedBy,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory SetlistVideoAttachment.fromJson(Map<String, dynamic> json) {
    return SetlistVideoAttachment(
      id: json['id'] as String? ?? 'vid_${DateTime.now().microsecondsSinceEpoch}',
      url: json['url'] as String? ?? '',
      title: json['title'] as String? ?? 'YouTube Reference Video',
      thumbnailUrl: json['thumbnail_url'] as String? ?? json['thumbnailUrl'] as String?,
      videoId: json['video_id'] as String? ?? json['videoId'] as String?,
      songId: json['song_id'] as String? ?? json['songId'] as String?,
      songTitle: json['song_title'] as String? ?? json['songTitle'] as String?,
      addedBy: json['added_by'] as String? ?? json['addedBy'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  bool matchesSong(Song song) {
    if (songId != null &&
        songId!.trim().isNotEmpty &&
        song.id.trim().isNotEmpty &&
        songId!.trim() == song.id.trim()) {
      return true;
    }
    if (songTitle != null &&
        songTitle!.trim().isNotEmpty &&
        song.title.trim().isNotEmpty &&
        songTitle!.trim().toLowerCase() == song.title.trim().toLowerCase()) {
      return true;
    }
    return false;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetlistVideoAttachment &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          url == other.url &&
          title == other.title &&
          songId == other.songId &&
          songTitle == other.songTitle;

  @override
  int get hashCode =>
      id.hashCode ^
      url.hashCode ^
      title.hashCode ^
      (songId?.hashCode ?? 0) ^
      (songTitle?.hashCode ?? 0);
}

@immutable
class SetlistViewer {
  final String userId;
  final String name;
  final String role;
  final String? avatarUrl;
  final DateTime viewedAt;

  const SetlistViewer({
    required this.userId,
    required this.name,
    this.role = 'Member',
    this.avatarUrl,
    required this.viewedAt,
  });

  SetlistViewer copyWith({
    String? userId,
    String? name,
    String? role,
    String? avatarUrl,
    DateTime? viewedAt,
  }) {
    return SetlistViewer(
      userId: userId ?? this.userId,
      name: name ?? this.name,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      viewedAt: viewedAt ?? this.viewedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'name': name,
      'role': role,
      'avatar_url': avatarUrl,
      'viewed_at': viewedAt.toIso8601String(),
    };
  }

  factory SetlistViewer.fromJson(Map<String, dynamic> json) {
    return SetlistViewer(
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      name: json['name'] as String? ?? 'Team Member',
      role: json['role'] as String? ?? 'Member',
      avatarUrl: json['avatar_url'] as String? ?? json['avatarUrl'] as String?,
      viewedAt: json['viewed_at'] != null
          ? DateTime.tryParse(json['viewed_at'].toString()) ?? DateTime.now()
          : (json['viewedAt'] != null
              ? DateTime.tryParse(json['viewedAt'].toString()) ?? DateTime.now()
              : DateTime.now()),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetlistViewer &&
          runtimeType == other.runtimeType &&
          userId == other.userId;

  @override
  int get hashCode => userId.hashCode;
}

@immutable
class SetlistCategory {
  final String id;
  final String name;
  final String icon;
  final List<Song> songs;
  final int? colorHex;

  const SetlistCategory({
    required this.id,
    required this.name,
    this.icon = '🎵',
    required this.songs,
    this.colorHex,
  });

  /// Helper to return a clean category name stripped of duplicate leading emoji
  String get cleanName {
    var cleaned = name.trim();
    if (icon.isNotEmpty && cleaned.startsWith(icon)) {
      cleaned = cleaned.substring(icon.length).trim();
    }
    final emojiRegex = RegExp(
      r'^[\u{1F300}-\u{1F9FF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}\u{1F600}-\u{1F64F}\u{1F680}-\u{1F6FF}⚡🕊️🎵✨📖🎸🎹🥁🙌]+\s*',
      unicode: true,
    );
    cleaned = cleaned.replaceFirst(emojiRegex, '').trim();
    return cleaned.isNotEmpty ? cleaned : name;
  }

  SetlistCategory copyWith({
    String? id,
    String? name,
    String? icon,
    List<Song>? songs,
    int? colorHex,
  }) {
    return SetlistCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      songs: songs ?? this.songs,
      colorHex: colorHex ?? this.colorHex,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': cleanName,
      'icon': icon,
      'songs': songs.map((s) => SongModel.fromEntity(s).toJson()).toList(),
      'color_hex': colorHex,
    };
  }

  factory SetlistCategory.fromJson(Map<String, dynamic> json) {
    final rawSongs = json['songs'] as List<dynamic>? ?? [];
    return SetlistCategory(
      id: json['id'] as String? ?? UniqueKey().toString(),
      name: json['name'] as String? ?? 'Category',
      icon: json['icon'] as String? ?? '🎵',
      songs: rawSongs.map((s) => SongModel.fromJson(s as Map<String, dynamic>)).toList(),
      colorHex: json['color_hex'] as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SetlistCategory &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          icon == other.icon &&
          listEquals(songs, other.songs);

  @override
  int get hashCode => id.hashCode ^ name.hashCode ^ icon.hashCode ^ songs.hashCode;
}

@immutable
class Setlist {
  final String id;
  final String eventId;
  final String eventTitle;
  final DateTime? eventDate;
  final String title;
  final String status;
  final String createdBy;
  final String? coverImageUrl;
  final List<SetlistCategory> categories;
  final List<SetlistViewer> viewers;
  final List<SetlistVideoAttachment> videoAttachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Setlist({
    required this.id,
    required this.eventId,
    this.eventTitle = '',
    this.eventDate,
    required this.title,
    this.status = 'Ready',
    this.createdBy = '',
    this.coverImageUrl,
    required this.categories,
    this.viewers = const [],
    this.videoAttachments = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  /// Factory for a default empty setlist for an event
  factory Setlist.initial({required String eventId, String eventTitle = '', DateTime? eventDate}) {
    final now = DateTime.now();
    return Setlist(
      id: 'setlist_${now.microsecondsSinceEpoch}',
      eventId: eventId,
      eventTitle: eventTitle,
      eventDate: eventDate ?? now,
      title: eventTitle.isNotEmpty ? '$eventTitle Song List' : '',
      status: 'Ready',
      createdBy: '',
      coverImageUrl: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
      categories: const [
        SetlistCategory(
          id: 'fast_songs',
          name: 'Fast Songs (Praise)',
          icon: '⚡',
          songs: [],
        ),
        SetlistCategory(
          id: 'slow_songs',
          name: 'Slow Songs (Worship)',
          icon: '🕊️',
          songs: [],
        ),
      ],
      viewers: const [],
      videoAttachments: const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  // Compatibility getters for legacy callers
  List<Song> get fastSongs => categories
      .firstWhere(
        (c) => c.name.toLowerCase().contains('fast'),
        orElse: () => const SetlistCategory(id: 'fast', name: 'Fast Songs', icon: '⚡', songs: []),
      )
      .songs;

  List<Song> get slowSongs => categories
      .firstWhere(
        (c) => c.name.toLowerCase().contains('slow'),
        orElse: () => const SetlistCategory(id: 'slow', name: 'Slow Songs', icon: '🕊️', songs: []),
      )
      .songs;

  List<Song> get allSongs => categories.expand((c) => c.songs).toList();
  int get songCount => allSongs.length;

  /// True when every category in this setlist has at least one song.
  bool get isComplete =>
      categories.isNotEmpty && categories.every((c) => c.songs.isNotEmpty);

  Setlist copyWith({
    String? id,
    String? eventId,
    String? eventTitle,
    DateTime? eventDate,
    String? title,
    String? status,
    String? createdBy,
    String? coverImageUrl,
    List<SetlistCategory>? categories,
    List<SetlistViewer>? viewers,
    List<SetlistVideoAttachment>? videoAttachments,
    DateTime? createdAt,
    DateTime? updatedAt,
    // legacy parameters
    List<Song>? fastSongs,
    List<Song>? slowSongs,
  }) {
    List<SetlistCategory> updatedCategories = categories ?? this.categories;
    if (fastSongs != null || slowSongs != null) {
      updatedCategories = updatedCategories.map((cat) {
        if (fastSongs != null && cat.name.toLowerCase().contains('fast')) {
          return cat.copyWith(songs: fastSongs);
        }
        if (slowSongs != null && cat.name.toLowerCase().contains('slow')) {
          return cat.copyWith(songs: slowSongs);
        }
        return cat;
      }).toList();
    }

    return Setlist(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      eventTitle: eventTitle ?? this.eventTitle,
      eventDate: eventDate ?? this.eventDate,
      title: title ?? this.title,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      coverImageUrl: coverImageUrl ?? this.coverImageUrl,
      categories: updatedCategories,
      viewers: viewers ?? this.viewers,
      videoAttachments: videoAttachments ?? this.videoAttachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId.isNotEmpty ? eventId : null,
      'event_title': eventTitle,
      'event_date': eventDate?.toIso8601String(),
      'title': title,
      'status': status,
      'created_by': createdBy,
      'cover_image_url': coverImageUrl,
      'categories': categories.map((c) => c.toJson()).toList(),
      'viewers': viewers.map((v) => v.toJson()).toList(),
      'video_attachments': videoAttachments.map((v) => v.toJson()).toList(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory Setlist.fromJson(Map<String, dynamic> json) {
    final rawCategories = json['categories'] as List<dynamic>? ?? [];
    final rawViewers = json['viewers'] as List<dynamic>? ?? [];
    final rawVideos = json['video_attachments'] as List<dynamic>? ??
        json['videoAttachments'] as List<dynamic>? ??
        json['youtube_videos'] as List<dynamic>? ??
        json['youtubeVideos'] as List<dynamic>? ??
        [];

    return Setlist(
      id: json['id'] as String? ?? '',
      eventId: json['event_id'] as String? ?? json['eventId'] as String? ?? '',
      eventTitle: json['event_title'] as String? ?? json['eventTitle'] as String? ?? '',
      eventDate: json['event_date'] != null
          ? DateTime.tryParse(json['event_date'].toString())
          : (json['eventDate'] != null ? DateTime.tryParse(json['eventDate'].toString()) : null),
      title: json['title'] as String? ?? 'Worship Setlist',
      status: json['status'] as String? ?? 'Ready',
      createdBy: json['created_by'] as String? ?? json['createdBy'] as String? ?? '',
      coverImageUrl: json['cover_image_url'] as String? ?? json['coverImageUrl'] as String?,
      categories: rawCategories
          .map((c) => SetlistCategory.fromJson(c as Map<String, dynamic>))
          .toList(),
      viewers: rawViewers
          .map((v) => SetlistViewer.fromJson(v as Map<String, dynamic>))
          .toList(),
      videoAttachments: rawVideos
          .map((v) => SetlistVideoAttachment.fromJson(v as Map<String, dynamic>))
          .toList(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Returns a copy of this setlist with the transpose offset updated for one specific song slot.
  /// Never mutates or touches the global Song Library entry.
  Setlist withSongTransposeOffset({
    required String categoryId,
    required int songIndex,
    required int transposeOffset,
  }) {
    final clampedOffset = transposeOffset.clamp(-11, 11);
    final updatedCategories = categories.map((cat) {
      if (cat.id != categoryId || songIndex < 0 || songIndex >= cat.songs.length) {
        return cat;
      }
      final updatedSongs = [...cat.songs];
      updatedSongs[songIndex] = updatedSongs[songIndex].copyWith(
        transposeOffset: clampedOffset,
      );
      return cat.copyWith(songs: updatedSongs);
    }).toList();

    return copyWith(
      categories: updatedCategories,
      updatedAt: DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Setlist &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          eventId == other.eventId &&
          title == other.title &&
          listEquals(categories, other.categories) &&
          listEquals(viewers, other.viewers) &&
          listEquals(videoAttachments, other.videoAttachments);

  @override
  int get hashCode =>
      id.hashCode ^
      eventId.hashCode ^
      title.hashCode ^
      categories.hashCode ^
      viewers.hashCode ^
      videoAttachments.hashCode;
}
