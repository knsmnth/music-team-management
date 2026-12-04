import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../entities/setlist.dart';

class YoutubeMetadataService {
  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 4),
    ),
  );

  /// Extracts the 11-character YouTube video ID from various URL formats
  static String? extractVideoId(String url) {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return null;

    final regExp = RegExp(
      r'(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?|shorts)\/|.*[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    );

    final match = regExp.firstMatch(cleanUrl);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  /// Returns standard high-quality YouTube video thumbnail URL
  static String getThumbnailUrl(String videoId) {
    return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
  }

  /// Fetches video title using YouTube's oEmbed API (no API key required)
  static Future<String> fetchVideoTitle(String url, {String? defaultTitle}) async {
    final videoId = extractVideoId(url);
    if (videoId == null) {
      return defaultTitle ?? 'Worship Reference Video';
    }

    try {
      final oEmbedUrl = 'https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=$videoId&format=json';
      final response = await _dio.get(oEmbedUrl);

      if (response.statusCode == 200 && response.data is Map) {
        final title = response.data['title'] as String?;
        if (title != null && title.trim().isNotEmpty) {
          return title.trim();
        }
      }
    } catch (e) {
      debugPrint('[YoutubeMetadataService] oEmbed title fetch error for $url: $e');
    }

    return defaultTitle ?? 'Worship Reference ($videoId)';
  }

  /// Creates a full SetlistVideoAttachment by resolving thumbnail and oEmbed title
  static Future<SetlistVideoAttachment> createAttachmentFromUrl(
    String url, {
    String? customTitle,
    String? songId,
    String? songTitle,
    String? addedBy,
  }) async {
    final videoId = extractVideoId(url);
    final validVideoId = videoId ?? '';
    final thumbnail = validVideoId.isNotEmpty ? getThumbnailUrl(validVideoId) : null;

    String resolvedTitle = customTitle?.trim() ?? '';
    if (resolvedTitle.isEmpty) {
      resolvedTitle = await fetchVideoTitle(url, defaultTitle: songTitle);
    }

    final cleanUrl = validVideoId.isNotEmpty
        ? 'https://www.youtube.com/watch?v=$validVideoId'
        : url.trim();

    return SetlistVideoAttachment(
      id: 'vid_${DateTime.now().microsecondsSinceEpoch}',
      url: cleanUrl,
      title: resolvedTitle,
      thumbnailUrl: thumbnail,
      videoId: validVideoId.isNotEmpty ? validVideoId : null,
      songId: songId,
      songTitle: songTitle,
      addedBy: addedBy,
      createdAt: DateTime.now(),
    );
  }

  /// Synchronously builds a [SetlistVideoAttachment] for instant auto-detection
  /// when a song with saved YouTube links is added to a Setlist lineup.
  static SetlistVideoAttachment createAttachmentSync({
    required String url,
    required String title,
    String? songId,
    String? songTitle,
    String? addedBy,
  }) {
    final videoId = extractVideoId(url);
    final validVideoId = videoId ?? '';
    final cleanUrl = validVideoId.isNotEmpty
        ? 'https://www.youtube.com/watch?v=$validVideoId'
        : url.trim();
    return SetlistVideoAttachment(
      id: 'vid_${DateTime.now().microsecondsSinceEpoch}_${validVideoId.isNotEmpty ? validVideoId : cleanUrl.hashCode.abs()}',
      url: cleanUrl,
      title: title.trim().isNotEmpty
          ? title.trim()
          : (songTitle ?? 'YouTube Reference'),
      thumbnailUrl: validVideoId.isNotEmpty ? getThumbnailUrl(validVideoId) : null,
      videoId: validVideoId.isNotEmpty ? validVideoId : null,
      songId: songId,
      songTitle: songTitle,
      addedBy: addedBy,
      createdAt: DateTime.now(),
    );
  }

  /// Opens the video URL: attempts native YouTube App first, then falls back to in-app browser
  static Future<bool> openVideo(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return false;

    final uri = Uri.parse(cleanUrl);

    try {
      // 1. Attempt to launch in native YouTube external application
      final launchedExternal = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (launchedExternal) return true;

      // 2. Fallback to in-app browser if external application couldn't launch
      return await launchUrl(
        uri,
        mode: LaunchMode.inAppBrowserView,
      );
    } catch (e) {
      debugPrint('[YoutubeMetadataService] Failed external launch, attempting in-app browser fallback: $e');
      try {
        return await launchUrl(
          uri,
          mode: LaunchMode.inAppBrowserView,
        );
      } catch (fallbackError) {
        debugPrint('[YoutubeMetadataService] Could not open URL: $fallbackError');
        return false;
      }
    }
  }
}
