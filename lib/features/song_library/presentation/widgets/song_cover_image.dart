import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/avatar_image_helper.dart';
import '../../domain/services/song_artwork_helper.dart';

/// Displays a song's cover photo cleanly with automatic YouTube/curated fallback
/// and a graceful music-note gradient placeholder while loading or offline.
class SongCoverImage extends StatelessWidget {
  final String? thumbnailUrl;
  final String title;
  final String? genre;
  final String? youtubeUrl;
  final double size;
  final double borderRadius;

  const SongCoverImage({
    super.key,
    required this.thumbnailUrl,
    required this.title,
    this.genre,
    this.youtubeUrl,
    this.size = 54,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final ytThumb = SongArtworkHelper.extractYouTubeThumbnail(youtubeUrl);
    final cleanExplicit = thumbnailUrl?.trim();
    final hasNonYoutubeExplicit = cleanExplicit != null &&
        cleanExplicit.isNotEmpty &&
        !cleanExplicit.contains('img.youtube.com/');
    final effectiveUrl = (ytThumb != null && ytThumb.isNotEmpty)
        ? ytThumb
        : (hasNonYoutubeExplicit
            ? cleanExplicit
            : SongArtworkHelper.pickCuratedUrl(title: title, genre: genre));

    final provider = getAvatarImageProvider(effectiveUrl);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: size,
        height: size,
        child: provider == null
            ? _buildPlaceholder()
            : Image(
                image: provider,
                width: size,
                height: size,
                fit: BoxFit.cover,
                frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                  if (wasSynchronouslyLoaded || frame != null) {
                    return child;
                  }
                  return _buildPlaceholder();
                },
                errorBuilder: (_, __, ___) => _buildPlaceholder(),
              ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E3A8A),
            AppTheme.primaryColor,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.music_note_rounded,
        color: Colors.white.withValues(alpha: 0.9),
        size: size * 0.44,
      ),
    );
  }
}
