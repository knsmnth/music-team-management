import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/config/app_update_config.dart';
import '../../domain/entities/app_version_info.dart';

class UpdateException implements Exception {
  final String message;
  const UpdateException(this.message);

  @override
  String toString() => message;
}

/// File entry discovered in a public Google Drive folder listing.
@immutable
class DriveFolderEntry {
  final String fileId;
  final String name;

  const DriveFolderEntry({
    required this.fileId,
    required this.name,
  });
}

/// Shared non-IO Google Drive release discovery and HTML parsing logic.
class GdriveUpdateBase {
  final Dio dio;

  GdriveUpdateBase({Dio? dio}) : dio = dio ?? _createDefaultDio();

  static Dio _createDefaultDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(minutes: 5),
        followRedirects: true,
        maxRedirects: 8,
        headers: {
          'Accept': '*/*',
        },
      ),
    );
  }

  /// Discovers the latest release from [folderIdOverride] (defaulting to
  /// [AppUpdateConfig.driveFolderId]) or a direct [fileIdOverride].
  ///
  /// Returns `null` when the configured Drive folder exists and is accessible
  /// but currently contains no `version.json` and no versioned `.apk` files.
  Future<AppVersionInfo?> fetchLatestVersion({
    String? fileIdOverride,
    String? folderIdOverride,
  }) async {
    final directFileId = (fileIdOverride ?? AppUpdateConfig.versionJsonFileId).trim();
    if (directFileId.isNotEmpty &&
        directFileId != 'YOUR_GDRIVE_VERSION_JSON_FILE_ID') {
      return _fetchVersionJsonByFileId(directFileId);
    }

    final folderId = (folderIdOverride ?? AppUpdateConfig.driveFolderId).trim();
    if (folderId.isEmpty) {
      throw const UpdateException(
        'Google Drive update folder ID is not configured yet.',
      );
    }

    final entries = await _fetchFolderEntries(folderId);
    if (entries.isEmpty) {
      return null;
    }

    // 1. Prefer `version.json` if present in the folder.
    final manifestEntry = entries.cast<DriveFolderEntry?>().firstWhere(
          (e) => e!.name.trim().toLowerCase() == 'version.json',
          orElse: () => null,
        );

    if (manifestEntry != null) {
      final manifest = await _fetchVersionJsonByFileId(
        manifestEntry.fileId,
        allowMissingDownloadTarget: true,
      );

      if (manifest.resolvedDownloadUrl.isNotEmpty) {
        return manifest;
      }

      // Auto-resolve the APK from the same Google Drive folder.
      final apkEntries = entries
          .where((e) => e.name.trim().toLowerCase().endsWith('.apk'))
          .toList();

      DriveFolderEntry? matchedApk;
      if (manifest.apkFileName.isNotEmpty) {
        final targetName = manifest.apkFileName.trim().toLowerCase();
        matchedApk = apkEntries.cast<DriveFolderEntry?>().firstWhere(
              (e) => e!.name.trim().toLowerCase() == targetName,
              orElse: () => null,
            );
      }

      matchedApk ??= _pickLatestApkEntry(apkEntries);
      if (matchedApk == null) {
        throw const UpdateException(
          'Found version.json in Google Drive folder, but no matching APK file was found.',
        );
      }

      return manifest.copyWith(
        apkFileId: matchedApk.fileId,
        apkFileName: matchedApk.name,
      );
    }

    // 2. Fallback: infer release version directly from versioned `.apk` filenames.
    return _pickHighestVersionedApk(entries);
  }

  Future<List<DriveFolderEntry>> _fetchFolderEntries(String folderId) async {
    final folderUrl = AppUpdateConfig.buildEmbeddedFolderViewUrl(folderId);
    try {
      final response = await dio.get<String>(
        folderUrl,
        options: Options(responseType: ResponseType.plain),
      );
      final html = response.data ?? '';
      if (!html.contains('flip-entries') &&
          (html.contains('ServiceLogin') || html.contains('accounts.google.com'))) {
        throw const UpdateException(
          'Google Drive folder is not publicly accessible. Set sharing to "Anyone with the link".',
        );
      }
      return parseEmbeddedFolderHtml(html);
    } on UpdateException {
      rethrow;
    } on DioException catch (e) {
      throw _mapDioError(e, 'scan Google Drive folder');
    }
  }

  Future<AppVersionInfo> _fetchVersionJsonByFileId(
    String fileId, {
    bool allowMissingDownloadTarget = false,
  }) async {
    final url = AppUpdateConfig.buildDriveDirectDownloadUrl(fileId);
    try {
      final response = await dio.get<String>(
        url,
        options: Options(responseType: ResponseType.plain),
      );

      final body = (response.data ?? '').trim();
      if (body.isEmpty) {
        throw const UpdateException('Empty version manifest returned from Google Drive.');
      }

      if (body.startsWith('<') || body.toLowerCase().contains('<!doctype html')) {
        throw const UpdateException(
          'Google Drive manifest is not publicly readable. Set sharing to "Anyone with the link".',
        );
      }

      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const UpdateException('Invalid version.json format on Google Drive.');
      }

      final info = AppVersionInfo.fromJson(decoded);
      if (info.version.isEmpty) {
        throw const UpdateException('Missing "version" field in Google Drive version.json.');
      }
      if (!allowMissingDownloadTarget && info.resolvedDownloadUrl.isEmpty) {
        throw const UpdateException('Missing APK file ID or download URL in version.json.');
      }
      return info;
    } on UpdateException {
      rethrow;
    } on DioException catch (e) {
      throw _mapDioError(e, 'fetch version.json');
    } on FormatException {
      throw const UpdateException('Google Drive version.json contains invalid JSON.');
    }
  }

  UpdateException _mapDioError(DioException e, String action) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return const UpdateException(
        'Unable to reach Google Drive. Check your internet connection.',
      );
    }
    return UpdateException(
      'Failed to $action (HTTP ${e.response?.statusCode ?? 'error'}).',
    );
  }

  /// Parses file IDs and titles from Google Drive's `embeddedfolderview` HTML.
  static List<DriveFolderEntry> parseEmbeddedFolderHtml(String html) {
    final entries = <DriveFolderEntry>[];
    final seenIds = <String>{};

    // Match each `flip-entry` container and extract its file ID + title.
    final entryRegex = RegExp(
      r'''id=["']entry-([^"']+)["'][\s\S]*?<div[^>]+class=["'][^"']*flip-entry-title[^"']*["'][^>]*>([\s\S]*?)</div>''',
      caseSensitive: false,
    );

    for (final match in entryRegex.allMatches(html)) {
      final fileId = match.group(1)?.trim() ?? '';
      final rawTitle = match.group(2) ?? '';
      final title = _decodeHtmlEntities(
        rawTitle.replaceAll(RegExp(r'<[^>]+>'), '').trim(),
      );
      if (fileId.isNotEmpty && title.isNotEmpty && seenIds.add(fileId)) {
        entries.add(DriveFolderEntry(fileId: fileId, name: title));
      }
    }

    if (entries.isNotEmpty) return entries;

    // Secondary pattern matching `/file/d/<id>/view` followed by `flip-entry-title`.
    final linkRegex = RegExp(
      r'''href=["']https?://drive\.google\.com/file/d/([^/"']+)/[^"']*["'][\s\S]*?<div[^>]+class=["'][^"']*flip-entry-title[^"']*["'][^>]*>([\s\S]*?)</div>''',
      caseSensitive: false,
    );

    for (final match in linkRegex.allMatches(html)) {
      final fileId = match.group(1)?.trim() ?? '';
      final rawTitle = match.group(2) ?? '';
      final title = _decodeHtmlEntities(
        rawTitle.replaceAll(RegExp(r'<[^>]+>'), '').trim(),
      );
      if (fileId.isNotEmpty && title.isNotEmpty && seenIds.add(fileId)) {
        entries.add(DriveFolderEntry(fileId: fileId, name: title));
      }
    }

    return entries;
  }

  static String _decodeHtmlEntities(String input) {
    return input
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&#x27;', "'");
  }

  static DriveFolderEntry? _pickLatestApkEntry(List<DriveFolderEntry> apkEntries) {
    if (apkEntries.isEmpty) return null;
    if (apkEntries.length == 1) return apkEntries.first;

    final parsed = _pickHighestVersionedApk(apkEntries);
    if (parsed != null) {
      return apkEntries.firstWhere(
        (e) => e.fileId == parsed.apkFileId,
        orElse: () => apkEntries.first,
      );
    }
    return apkEntries.first;
  }

  static AppVersionInfo? _pickHighestVersionedApk(List<DriveFolderEntry> entries) {
    AppVersionInfo? best;
    for (final entry in entries) {
      final parsed = AppVersionInfo.tryFromApkFileName(entry.name, entry.fileId);
      if (parsed == null) continue;
      if (best == null || parsed.isNewerThan(best.version, best.buildNumber)) {
        best = parsed;
      }
    }
    return best;
  }

  /// Extracts the direct confirmed download URL from Google Drive's large-file
  /// virus-scan confirmation HTML interstitial.
  static String extractConfirmUrlFromHtml(String html, String fileId) {
    final formMatch = RegExp(
      r'''<form[^>]+id=["']download-form["'][^>]+action=["']([^"']+)["']''',
      caseSensitive: false,
    ).firstMatch(html);

    final actionBase = (formMatch?.group(1) ?? 'https://drive.usercontent.google.com/download')
        .replaceAll('&amp;', '&');

    final params = <String, String>{};
    final inputRegex = RegExp(
      r'''<input[^>]+type=["']hidden["'][^>]*>''',
      caseSensitive: false,
    );
    for (final match in inputRegex.allMatches(html)) {
      final tag = match.group(0) ?? '';
      final nameMatch = RegExp(r'''name=["']([^"']+)["']''').firstMatch(tag);
      final valueMatch = RegExp(r'''value=["']([^"']*)["']''').firstMatch(tag);
      if (nameMatch != null && valueMatch != null) {
        params[nameMatch.group(1)!] = valueMatch.group(1)!;
      }
    }

    if (params.isNotEmpty) {
      final uri = Uri.parse(actionBase);
      return uri.replace(queryParameters: {...uri.queryParameters, ...params}).toString();
    }

    final confirmMatch = RegExp(r'''confirm=([0-9A-Za-z_-]+)''').firstMatch(html);
    if (confirmMatch != null) {
      final token = confirmMatch.group(1)!;
      return 'https://drive.usercontent.google.com/download?id=${fileId.trim()}&export=download&confirm=$token';
    }

    return AppUpdateConfig.buildDriveDirectDownloadUrl(fileId, confirm: true);
  }

  /// Checks for the ZIP/APK `PK` magic bytes (`0x50, 0x4B`).
  static bool isValidApkHeader(List<int> bytes) {
    return bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  }
}
