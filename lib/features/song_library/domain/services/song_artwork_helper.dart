import '../../data/dummy_song_data.dart';
import '../entities/song.dart';
import 'song_youtube_helper.dart';

class PresetSongCover {
  final String label;
  final String url;

  const PresetSongCover({
    required this.label,
    required this.url,
  });
}

/// Resolves curated worship cover artwork, YouTube thumbnails, and deterministic
/// fallback photos so every song in the library has a valid cover image.
class SongArtworkHelper {
  SongArtworkHelper._();

  static const List<PresetSongCover> presetCovers = [
    PresetSongCover(
      label: 'Acoustic Guitar',
      url: 'https://images.unsplash.com/photo-1510915361894-db8b60106cb1?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Piano & Keys',
      url: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Studio Mic',
      url: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Ocean Worship',
      url: 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Mountain Horizon',
      url: 'https://images.unsplash.com/photo-1470071459604-3b5ec3a7fe05?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Praise Lights',
      url: 'https://images.unsplash.com/photo-1514525253161-7a46d19cd819?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Grace Sunrise',
      url: 'https://images.unsplash.com/photo-1445307806294-bff7f67ff225?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Sanctuary Stage',
      url: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Starlit Sky',
      url: 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&q=80&w=400',
    ),
    PresetSongCover(
      label: 'Alpine Peaks',
      url: 'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&q=80&w=400',
    ),
  ];

  static final RegExp _ytRegex = RegExp(
    r'(?:youtube\.com\/(?:watch\?v=|embed\/|shorts\/)|youtu\.be\/)([A-Za-z0-9_-]{11})',
    caseSensitive: false,
  );

  /// Derives a YouTube thumbnail URL when [youtubeUrl] contains a valid video ID.
  static String? extractYouTubeThumbnail(String? youtubeUrl) {
    if (youtubeUrl == null || youtubeUrl.trim().isEmpty) return null;
    final match = _ytRegex.firstMatch(youtubeUrl.trim());
    final videoId = match?.group(1);
    if (videoId == null || videoId.isEmpty) return null;
    return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
  }

  /// Deterministically picks a curated cover URL using [title] and [genre].
  static String pickCuratedUrl({
    required String title,
    String? genre,
  }) {
    final seed = '${genre?.trim().toLowerCase() ?? ''}|${title.trim().toLowerCase()}';
    int hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7fffffff;
    }
    return presetCovers[hash % presetCovers.length].url;
  }

  /// Resolves the best cover image URL for [song], prioritizing any attached
  /// YouTube thumbnail first, then custom/preset photos, known dummy songs,
  /// or curated artwork.
  static String resolveCoverUrl(Song song) {
    final ytThumb = extractYouTubeThumbnail(song.youtubeUrl) ??
        SongYoutubeHelper.extractLinks(song)
            .map((l) => l.thumbnailUrl)
            .whereType<String>()
            .firstOrNull;
    if (ytThumb != null && ytThumb.isNotEmpty) {
      return ytThumb;
    }

    final existing = song.thumbnailUrl?.trim();
    if (existing != null &&
        existing.isNotEmpty &&
        !existing.contains('img.youtube.com/')) {
      return existing;
    }

    final normalizedTitle = song.title.trim().toLowerCase();
    for (final dummy in DummySongData.songList) {
      if (dummy.title.trim().toLowerCase() == normalizedTitle &&
          dummy.thumbnailUrl != null &&
          dummy.thumbnailUrl!.isNotEmpty) {
        return dummy.thumbnailUrl!;
      }
    }

    return pickCuratedUrl(title: song.title, genre: song.genre);
  }
}
