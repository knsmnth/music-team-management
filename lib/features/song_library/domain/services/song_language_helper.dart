import '../entities/song.dart';

/// Manages song language categorization (Tagalog, Bisaya, English) using
/// ChordPro `{language: ...}` metadata directives and keyword fallback.
class SongLanguageHelper {
  SongLanguageHelper._();

  static const String tagalog = 'Tagalog';
  static const String bisaya = 'Bisaya';
  static const String english = 'English';

  static const List<String> languageOptions = [
    tagalog,
    bisaya,
    english,
  ];

  static const List<String> filterOptions = [
    'All',
    tagalog,
    bisaya,
    english,
  ];

  static final RegExp _directiveRegex = RegExp(
    r'^\s*\{language\s*:\s*([^}]+)\}\s*$',
    caseSensitive: false,
    multiLine: true,
  );

  static const List<String> _bisayaMarkers = [
    'walay rason',
    'walay makalabaw',
    'walay',
    'ginoo',
    'kanimo',
    'nimo',
    'akong',
    'iyang',
    'kasingkasing',
    'pagdayeg',
    'kinabuhi',
    'kalipay',
    'kagawasan',
    'magadayeg',
    'daygon',
    'gihatag',
    'gisaligan',
    'gugma mo',
    'gugma',
    'pagkaanindot',
    'takus ka',
    'takus',
    'himayaon',
    'himaya',
    'kusog',
    'pasalamat',
    'grasya',
    'labaw sa tanan',
    'ikaw ang',
    'ikaw lamang',
    'victory band',
    'jerome suson',
    'bisaya worship',
    'bisaya praise',
    'bisaya',
    'cebuano',
    'visayan',
  ];

  static const List<String> _tagalogMarkers = [
    'lilim',
    'panginoon',
    'diyos',
    'dios',
    'hesus',
    'puso',
    'buhay',
    'papuri',
    'pupurihin',
    'salamat',
    'walang hanggan',
    'dakila',
    'dakilang',
    'katapatan',
    'tapat',
    'kaluwalhatian',
    'pag-ibig',
    'pag-asa',
    'banal',
    'tahanan',
    'biyaya',
    'sukdulang',
    'karapat-dapat',
    'presensya',
    'kasama natin',
    'kay buti',
    'sa akin',
    'sa lilim mo',
    'victory worship',
    'musikatha',
    'papuri singers',
    'faithmusic manila',
    'rommel guevara',
    'malayang pilipino',
    'tagalog',
    'filipino',
  ];

  /// Normalizes any raw string to one of [Tagalog], [Bisaya], or [English], or null.
  static String? normalizeLanguage(String? raw) {
    final clean = raw?.trim().toLowerCase() ?? '';
    if (clean.isEmpty) return null;
    if (clean == 'tagalog' || clean == 'tagog' || clean == 'filipino') {
      return tagalog;
    }
    if (clean == 'bisaya' || clean == 'cebuano' || clean == 'visayan') {
      return bisaya;
    }
    if (clean == 'english' || clean == 'en') {
      return english;
    }
    return null;
  }

  /// Extracts an explicit `{language: ...}` directive from [content], if present.
  static String? extractExplicitLanguage(String content) {
    final match = _directiveRegex.firstMatch(content);
    if (match == null) return null;
    return normalizeLanguage(match.group(1));
  }

  /// Resolves the language category for [song] from its `{language: ...}` directive
  /// or by detecting Bisaya/Tagalog markers in title, artist, and lyrics.
  static String resolveLanguage(Song song) {
    final explicit = extractExplicitLanguage(song.content);
    if (explicit != null) return explicit;

    final haystack =
        '${song.title} ${song.artist} ${song.content}'.toLowerCase();

    final bisayaScore = _countMarkerHits(haystack, _bisayaMarkers);
    final tagalogScore = _countMarkerHits(haystack, _tagalogMarkers);

    if (bisayaScore > tagalogScore) return bisaya;
    if (tagalogScore > 0) return tagalog;
    if (bisayaScore > 0) return bisaya;
    return english;
  }

  /// Returns true when [song] matches [languageFilter] ('All', null, or empty matches all).
  static bool matchesLanguage(Song song, String? languageFilter) {
    final clean = languageFilter?.trim() ?? '';
    if (clean.isEmpty || clean.toLowerCase() == 'all') return true;
    final target = normalizeLanguage(clean) ?? clean;
    return resolveLanguage(song).toLowerCase() == target.toLowerCase();
  }

  static int _countMarkerHits(String haystack, List<String> markers) {
    var count = 0;
    for (final marker in markers) {
      if (haystack.contains(marker)) count++;
    }
    return count;
  }

  /// Removes any `{language: ...}` directive lines so the lyrics editor stays clean.
  static String stripLanguageDirective(String content) {
    return content
        .replaceAll(RegExp(r'^[ \t]*\{language\s*:[^}]*\}[ \t]*\r?\n?', caseSensitive: false, multiLine: true), '')
        .trim();
  }

  /// Prepends `{language: <normalized>}` cleanly to [content] after stripping older tags.
  static String applyLanguageDirective(String content, String language) {
    final normalized = normalizeLanguage(language) ?? english;
    final cleaned = stripLanguageDirective(content);
    if (cleaned.isEmpty) {
      return '{language: $normalized}';
    }
    return '{language: $normalized}\n$cleaned';
  }
}
