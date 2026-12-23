import 'package:flutter/foundation.dart';
import '../entities/song.dart';

/// Represents a single YouTube reference link attached to a [Song].
@immutable
class SongYoutubeLink {
  final String url;
  final String title;
  final String? videoId;

  const SongYoutubeLink({
    required this.url,
    required this.title,
    this.videoId,
  });

  String? get thumbnailUrl =>
      videoId != null && videoId!.isNotEmpty
          ? 'https://img.youtube.com/vi/$videoId/hqdefault.jpg'
          : null;

  String get dedupeKey =>
      (videoId != null && videoId!.isNotEmpty) ? videoId! : url.trim().toLowerCase();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SongYoutubeLink &&
          runtimeType == other.runtimeType &&
          dedupeKey == other.dedupeKey;

  @override
  int get hashCode => dedupeKey.hashCode;
}

/// Manages one or more YouTube reference links stored on a [Song] via hidden
/// ChordPro `{youtube: url | title}` directives alongside `song.youtubeUrl`.
///
/// Storing directives inside `song.content` guarantees seamless Supabase cloud
/// sync across devices with zero database schema changes, while `ChordProView`
/// automatically hides all `{directive: ...}` lines from rendered lyrics.
class SongYoutubeHelper {
  static final RegExp _directiveRegex = RegExp(
    r'^\s*\{youtube\s*:\s*([^}]+)\}\s*$',
    caseSensitive: false,
    multiLine: true,
  );

  static final RegExp _videoIdRegex = RegExp(
    r'(?:youtube\.com\/(?:[^\/\n\s]+\/\S+\/|(?:v|e(?:mbed)?|shorts)\/|.*[?&]v=)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
    caseSensitive: false,
  );

  static String? extractVideoId(String url) {
    final clean = url.trim();
    if (clean.isEmpty) return null;
    final match = _videoIdRegex.firstMatch(clean);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  static String normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final videoId = extractVideoId(trimmed);
    if (videoId != null && videoId.isNotEmpty) {
      return 'https://www.youtube.com/watch?v=$videoId';
    }
    return trimmed;
  }

  static SongYoutubeLink fromRawUrl(
    String rawUrl, {
    String? title,
    String fallbackTitle = 'YouTube Reference',
  }) {
    final normalized = normalizeUrl(rawUrl);
    final videoId = extractVideoId(normalized);
    final resolvedTitle =
        (title != null && title.trim().isNotEmpty) ? title.trim() : fallbackTitle;
    return SongYoutubeLink(
      url: normalized,
      title: resolvedTitle,
      videoId: videoId,
    );
  }

  static final RegExp _placeholderUrlRegex = RegExp(
    r'youtube\.com/watch\?v=example\d*$',
    caseSensitive: false,
  );

  static bool isPlaceholderUrl(String url) =>
      _placeholderUrlRegex.hasMatch(url.trim());

  /// Extracts all deduplicated YouTube links stored on [song] (from both
  /// `{youtube: ...}` directives in `content` and legacy `song.youtubeUrl`).
  static List<SongYoutubeLink> extractLinks(Song song) {
    final results = <SongYoutubeLink>[];
    final seen = <String>{};

    void addIfNew(SongYoutubeLink link) {
      if (link.url.trim().isEmpty || isPlaceholderUrl(link.url)) return;
      if (seen.add(link.dedupeKey)) {
        results.add(link);
      }
    }

    for (final match in _directiveRegex.allMatches(song.content)) {
      final raw = match.group(1)?.trim() ?? '';
      if (raw.isEmpty) continue;
      final pipeIdx = raw.indexOf('|');
      final rawUrl = (pipeIdx >= 0 ? raw.substring(0, pipeIdx) : raw).trim();
      final rawTitle = pipeIdx >= 0 ? raw.substring(pipeIdx + 1).trim() : '';
      if (rawUrl.isEmpty || isPlaceholderUrl(rawUrl)) continue;
      addIfNew(
        fromRawUrl(
          rawUrl,
          title: rawTitle.isNotEmpty ? rawTitle : song.title,
          fallbackTitle: song.title.isNotEmpty ? song.title : 'YouTube Reference',
        ),
      );
    }

    if (song.youtubeUrl != null &&
        song.youtubeUrl!.trim().isNotEmpty &&
        !isPlaceholderUrl(song.youtubeUrl!)) {
      addIfNew(
        fromRawUrl(
          song.youtubeUrl!,
          title: song.title.isNotEmpty ? song.title : 'YouTube Reference',
          fallbackTitle: song.title.isNotEmpty ? song.title : 'YouTube Reference',
        ),
      );
    }

    return results;
  }

  static bool _matchesSongCandidate(Song target, Song candidate) {
    if (candidate.id.isNotEmpty && candidate.id == target.id) {
      return true;
    }
    final targetTitle = target.title.trim().toLowerCase();
    final candidateTitle = candidate.title.trim().toLowerCase();
    if (targetTitle.isEmpty || candidateTitle != targetTitle) {
      return false;
    }
    final targetArtist = target.artist.trim().toLowerCase();
    final candidateArtist = candidate.artist.trim().toLowerCase();
    if (targetArtist.isEmpty || candidateArtist.isEmpty) {
      return true;
    }
    return candidateArtist == targetArtist ||
        candidateArtist.contains(targetArtist) ||
        targetArtist.contains(candidateArtist);
  }

  /// Finds the best matching song in [librarySongs] by exact ID first, then by
  /// normalized title + artist, then by normalized title alone (preferring
  /// matches that already carry saved YouTube links).
  static Song? findLibraryMatch(Song target, List<Song> librarySongs) {
    if (librarySongs.isEmpty) return null;

    final candidates = librarySongs
        .where((c) => _matchesSongCandidate(target, c))
        .toList();
    if (candidates.isEmpty) {
      final targetTitle = target.title.trim().toLowerCase();
      if (targetTitle.isEmpty) return null;
      for (final c in librarySongs) {
        if (c.title.trim().toLowerCase() == targetTitle) {
          candidates.add(c);
        }
      }
    }
    if (candidates.isEmpty) return null;

    // Prefer an exact ID match that has YouTube links, then any match with
    // YouTube links, then exact ID match, then first title match.
    for (final c in candidates) {
      if (c.id == target.id && extractLinks(c).isNotEmpty) return c;
    }
    for (final c in candidates) {
      if (extractLinks(c).isNotEmpty) return c;
    }
    for (final c in candidates) {
      if (c.id == target.id) return c;
    }
    return candidates.first;
  }

  /// Extracts all deduplicated YouTube links for [song], merging links stored
  /// directly on [song] with links from ALL matching My Library copies (by ID
  /// or normalized title/artist).
  static List<SongYoutubeLink> extractLinksWithLibrary(
    Song song,
    List<Song> librarySongs,
  ) {
    final results = <SongYoutubeLink>[];
    final seen = <String>{};

    void addAll(List<SongYoutubeLink> links) {
      for (final link in links) {
        if (link.url.trim().isEmpty || isPlaceholderUrl(link.url)) continue;
        if (seen.add(link.dedupeKey)) {
          results.add(link);
        }
      }
    }

    addAll(extractLinks(song));
    for (final candidate in librarySongs) {
      if (_matchesSongCandidate(song, candidate)) {
        addAll(extractLinks(candidate));
      }
    }

    return results;
  }

  static final RegExp _rawYoutubeUrlRegex = RegExp(
    r'https?:\/\/(?:www\.|m\.)?(?:youtube\.com\/(?:watch\?[^\s\]\)]*v=[a-zA-Z0-9_-]{11}[^\s\]\)]*|shorts\/[a-zA-Z0-9_-]{11}[^\s\]\)]*|embed\/[a-zA-Z0-9_-]{11}[^\s\]\)]*)|youtu\.be\/[a-zA-Z0-9_-]{11}[^\s\]\)]*)',
    caseSensitive: false,
  );

  /// Removes all `{youtube: ...}` directive lines so the lyrics editor stays clean.
  static String stripYoutubeDirectives(String content) {
    final lines = content.split('\n');
    final filtered = lines.where((line) => !_directiveRegex.hasMatch(line));
    return filtered.join('\n').trimLeft();
  }

  /// Extracts any raw YouTube URLs found in [content] and returns both the
  /// extracted [SongYoutubeLink]s and the cleaned content with URLs removed.
  static ({String cleanedContent, List<SongYoutubeLink> extractedLinks})
      extractAndStripRawYoutubeUrls(
    String content, {
    String fallbackTitle = 'YouTube Reference',
  }) {
    final extracted = <SongYoutubeLink>[];
    final seen = <String>{};

    final withoutDirectives = stripYoutubeDirectives(content);
    final cleanedLines = <String>[];

    for (final line in withoutDirectives.split('\n')) {
      var updatedLine = line;
      for (final match in _rawYoutubeUrlRegex.allMatches(line)) {
        final rawUrl = match.group(0);
        if (rawUrl == null || rawUrl.trim().isEmpty || isPlaceholderUrl(rawUrl)) {
          continue;
        }
        final link = fromRawUrl(
          rawUrl,
          title: fallbackTitle,
          fallbackTitle: fallbackTitle,
        );
        if (seen.add(link.dedupeKey)) {
          extracted.add(link);
        }
      }
      updatedLine = updatedLine.replaceAll(_rawYoutubeUrlRegex, '').trimRight();
      // Skip lines that became completely empty solely from removing a URL
      if (line.trim().isNotEmpty && updatedLine.trim().isEmpty) {
        continue;
      }
      cleanedLines.add(updatedLine);
    }

    return (
      cleanedContent: cleanedLines.join('\n').trimLeft(),
      extractedLinks: extracted,
    );
  }

  /// Applies [links] as `{youtube: url | title}` directives in `content` and
  /// updates `song.youtubeUrl` to the first link (or `null` when empty).
  static Song withLinks(Song song, List<SongYoutubeLink> links) {
    final deduped = <SongYoutubeLink>[];
    final seen = <String>{};
    for (final link in links) {
      final cleanUrl = normalizeUrl(link.url);
      if (cleanUrl.isEmpty) continue;
      final normalizedLink = SongYoutubeLink(
        url: cleanUrl,
        title: link.title.trim().isNotEmpty
            ? link.title.trim().replaceAll('}', '').replaceAll('{', '')
            : (song.title.isNotEmpty ? song.title : 'YouTube Reference'),
        videoId: extractVideoId(cleanUrl),
      );
      if (seen.add(normalizedLink.dedupeKey)) {
        deduped.add(normalizedLink);
      }
    }

    final cleanBody = stripYoutubeDirectives(song.content);
    if (deduped.isEmpty) {
      return song.copyWith(
        content: cleanBody,
        clearYoutubeUrl: true,
        updatedAt: DateTime.now(),
      );
    }

    final directives = deduped
        .map((l) => '{youtube: ${l.url} | ${l.title}}')
        .join('\n');
    final updatedContent =
        cleanBody.isEmpty ? directives : '$directives\n$cleanBody';

    return song.copyWith(
      content: updatedContent,
      youtubeUrl: deduped.first.url,
      updatedAt: DateTime.now(),
    );
  }

  static Song addLink(Song song, SongYoutubeLink link) {
    final existing = extractLinks(song);
    return withLinks(song, [...existing, link]);
  }

  static Song removeLink(Song song, SongYoutubeLink target) {
    final remaining = extractLinks(song)
        .where((l) => l.dedupeKey != target.dedupeKey)
        .toList();
    return withLinks(song, remaining);
  }
}
