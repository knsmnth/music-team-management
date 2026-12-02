/// Configuration for Google Drive-hosted application updates.
///
/// The app scans the public Google Drive folder [driveFolderId] for:
/// 1. A `version.json` manifest (see `docs/version.json.example`). If `apkFileId`
///    is omitted inside `version.json`, the app automatically resolves the `.apk`
///    file inside the same folder.
/// 2. Versioned `.apk` files directly (e.g. `bansay-v1.0.1+2.apk`) when no
///    `version.json` is present.
class AppUpdateConfig {
  AppUpdateConfig._();

  /// Public Google Drive folder ID ("APP Update") hosting release files.
  static const String driveFolderId = '17GigfXXXEhonGsrFveX6WVj9IwMbXp6o';

  /// Shareable URL for the Google Drive update folder (used as browser fallback).
  static const String driveFolderUrl =
      'https://drive.google.com/drive/folders/$driveFolderId?usp=sharing';

  /// Optional fixed Google Drive file ID for `version.json` if bypassing
  /// folder discovery. Leave empty to auto-discover from [driveFolderId].
  static const String versionJsonFileId = '';

  /// Fallback app version & build number matching `pubspec.yaml` (`1.0.1+2`),
  /// used on non-Android platforms or when native package info is unavailable.
  static const String fallbackVersion = '1.0.1';
  static const int fallbackBuildNumber = 2;

  /// Returns `true` when either a Drive folder ID or manifest file ID is set.
  static bool get isConfigured =>
      driveFolderId.trim().isNotEmpty ||
      (versionJsonFileId.trim().isNotEmpty &&
          versionJsonFileId != 'YOUR_GDRIVE_VERSION_JSON_FILE_ID');

  /// Server-rendered embedded Drive folder listing URL.
  static String buildEmbeddedFolderViewUrl([String? folderId]) {
    final id = (folderId ?? driveFolderId).trim();
    return 'https://drive.google.com/embeddedfolderview?id=$id#list';
  }

  /// Builds a direct download URL for a Google Drive file ID.
  static String buildDriveDirectDownloadUrl(String fileId, {bool confirm = false}) {
    final trimmed = fileId.trim();
    if (confirm) {
      return 'https://drive.usercontent.google.com/download?id=$trimmed&export=download&confirm=t';
    }
    return 'https://drive.google.com/uc?export=download&id=$trimmed';
  }

  /// Builds a shareable Google Drive view URL for browser fallback.
  static String buildDriveViewUrl(String fileId) {
    final trimmed = fileId.trim();
    if (trimmed.isEmpty) return driveFolderUrl;
    return 'https://drive.google.com/file/d/$trimmed/view';
  }
}
