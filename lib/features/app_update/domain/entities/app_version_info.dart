import 'package:flutter/foundation.dart';
import '../../../../core/config/app_update_config.dart';

/// Represents remote release metadata parsed from Google Drive `version.json`
/// or inferred from a versioned `.apk` filename inside the update folder.
@immutable
class AppVersionInfo {
  final String version;
  final int buildNumber;
  final String apkFileId;
  final String apkFileName;
  final String apkDownloadUrl;
  final String releaseNotes;
  final bool forceUpdate;

  const AppVersionInfo({
    required this.version,
    required this.buildNumber,
    required this.apkFileId,
    this.apkFileName = '',
    this.apkDownloadUrl = '',
    this.releaseNotes = '',
    this.forceUpdate = false,
  });

  factory AppVersionInfo.fromJson(Map<String, dynamic> json) {
    final rawBuild = json['buildNumber'] ?? json['build_number'] ?? 0;
    final parsedBuild = rawBuild is int
        ? rawBuild
        : int.tryParse(rawBuild.toString().trim()) ?? 0;

    return AppVersionInfo(
      version: (json['version'] as String? ?? '').trim(),
      buildNumber: parsedBuild,
      apkFileId: (json['apkFileId'] ?? json['apk_file_id'] ?? '').toString().trim(),
      apkFileName: (json['apkFileName'] ?? json['apk_file_name'] ?? '').toString().trim(),
      apkDownloadUrl: (json['apkDownloadUrl'] ?? json['apk_download_url'] ?? '').toString().trim(),
      releaseNotes: (json['releaseNotes'] ?? json['release_notes'] ?? '').toString().trim(),
      forceUpdate: json['forceUpdate'] == true || json['force_update'] == true,
    );
  }

  /// Attempts to parse version and optional build number from an APK filename
  /// such as `bansay-v1.0.1+2.apk`, `Bansay_1.0.1_2.apk`, or `app-1.2.0.apk`.
  static AppVersionInfo? tryFromApkFileName(String fileName, String fileId) {
    final trimmedName = fileName.trim();
    if (!trimmedName.toLowerCase().endsWith('.apk') || fileId.trim().isEmpty) {
      return null;
    }

    final baseName = trimmedName.substring(0, trimmedName.length - 4);
    final match = RegExp(
      r'(?:^|[^0-9])v?(\d+\.\d+(?:\.\d+)?)(?:[+_-](\d+))?(?:$|[^0-9])',
      caseSensitive: false,
    ).firstMatch(baseName);

    if (match == null) return null;

    final version = match.group(1)!;
    final buildNumber = int.tryParse(match.group(2) ?? '') ?? 0;

    return AppVersionInfo(
      version: version,
      buildNumber: buildNumber,
      apkFileId: fileId.trim(),
      apkFileName: trimmedName,
      releaseNotes: 'Release package: $trimmedName',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'version': version,
      'buildNumber': buildNumber,
      'apkFileId': apkFileId,
      'apkFileName': apkFileName,
      'apkDownloadUrl': apkDownloadUrl,
      'releaseNotes': releaseNotes,
      'forceUpdate': forceUpdate,
    };
  }

  AppVersionInfo copyWith({
    String? version,
    int? buildNumber,
    String? apkFileId,
    String? apkFileName,
    String? apkDownloadUrl,
    String? releaseNotes,
    bool? forceUpdate,
  }) {
    return AppVersionInfo(
      version: version ?? this.version,
      buildNumber: buildNumber ?? this.buildNumber,
      apkFileId: apkFileId ?? this.apkFileId,
      apkFileName: apkFileName ?? this.apkFileName,
      apkDownloadUrl: apkDownloadUrl ?? this.apkDownloadUrl,
      releaseNotes: releaseNotes ?? this.releaseNotes,
      forceUpdate: forceUpdate ?? this.forceUpdate,
    );
  }

  /// Display label such as `v1.0.1 (Build 2)` or `v1.0.1`.
  String get displayLabel =>
      buildNumber > 0 ? 'v$version (Build $buildNumber)' : 'v$version';

  /// Direct binary download URL, preferring an explicit URL when supplied.
  String get resolvedDownloadUrl {
    if (apkDownloadUrl.isNotEmpty) {
      return apkDownloadUrl;
    }
    if (apkFileId.isNotEmpty) {
      return AppUpdateConfig.buildDriveDirectDownloadUrl(apkFileId, confirm: true);
    }
    return '';
  }

  /// Shareable Drive view link used for browser fallback on non-Android platforms.
  String get resolvedFallbackViewUrl {
    if (apkFileId.isNotEmpty) {
      return AppUpdateConfig.buildDriveViewUrl(apkFileId);
    }
    if (apkDownloadUrl.isNotEmpty) {
      return apkDownloadUrl;
    }
    return AppUpdateConfig.driveFolderUrl;
  }

  /// Returns `true` when this remote release is newer than the installed build.
  bool isNewerThan(String installedVersion, int installedBuildNumber) {
    final semverDiff = compareSemanticVersions(version, installedVersion);
    if (semverDiff > 0) return true;
    if (semverDiff < 0) return false;
    return buildNumber > installedBuildNumber;
  }

  /// Compares two semantic version strings (`major.minor.patch`, ignoring `+build`).
  /// Returns `> 0` if [a] > [b], `< 0` if [a] < [b], and `0` if equal.
  static int compareSemanticVersions(String a, String b) {
    final partsA = _parseVersionSegments(a);
    final partsB = _parseVersionSegments(b);
    final maxLen = partsA.length > partsB.length ? partsA.length : partsB.length;

    for (var i = 0; i < maxLen; i++) {
      final segA = i < partsA.length ? partsA[i] : 0;
      final segB = i < partsB.length ? partsB[i] : 0;
      if (segA != segB) {
        return segA.compareTo(segB);
      }
    }
    return 0;
  }

  static List<int> _parseVersionSegments(String raw) {
    final withoutBuild = raw.split('+').first.split('-').first.trim();
    if (withoutBuild.isEmpty) return [0];
    return withoutBuild.split('.').map((segment) {
      final digits = segment.replaceAll(RegExp(r'[^0-9]'), '');
      return int.tryParse(digits) ?? 0;
    }).toList();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppVersionInfo &&
          runtimeType == other.runtimeType &&
          version == other.version &&
          buildNumber == other.buildNumber &&
          apkFileId == other.apkFileId &&
          apkFileName == other.apkFileName &&
          apkDownloadUrl == other.apkDownloadUrl &&
          releaseNotes == other.releaseNotes &&
          forceUpdate == other.forceUpdate;

  @override
  int get hashCode =>
      version.hashCode ^
      buildNumber.hashCode ^
      apkFileId.hashCode ^
      apkFileName.hashCode ^
      apkDownloadUrl.hashCode ^
      releaseNotes.hashCode ^
      forceUpdate.hashCode;
}
