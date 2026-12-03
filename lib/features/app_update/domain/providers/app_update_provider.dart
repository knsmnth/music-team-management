import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_update_config.dart';
import '../../../../core/services/local_user_cache_stub.dart'
    if (dart.library.io) '../../../../core/services/local_user_cache_io.dart'
    as file_cache;
import '../../domain/entities/app_version_info.dart';
import '../../data/services/android_app_installer_channel.dart';
import '../../data/services/app_update_preferences_service.dart';
import '../../data/services/gdrive_update_service.dart';

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  awaitingPermission,
  readyToInstall,
  error,
}

@immutable
class AppUpdateState {
  final AppUpdateStatus status;
  final String installedVersion;
  final int installedBuildNumber;
  final AppVersionInfo? latestVersion;
  final double downloadProgress;
  final int receivedBytes;
  final int totalBytes;
  final String? downloadedApkPath;
  final bool autoCheckEnabled;
  final DateTime? lastCheckedAt;
  final String? errorMessage;
  final bool shouldShowStartupPrompt;

  const AppUpdateState({
    this.status = AppUpdateStatus.idle,
    this.installedVersion = AppUpdateConfig.fallbackVersion,
    this.installedBuildNumber = AppUpdateConfig.fallbackBuildNumber,
    this.latestVersion,
    this.downloadProgress = 0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.downloadedApkPath,
    this.autoCheckEnabled = true,
    this.lastCheckedAt,
    this.errorMessage,
    this.shouldShowStartupPrompt = false,
  });

  bool get hasAvailableUpdate {
    final remote = latestVersion;
    if (remote == null) return false;
    return remote.isNewerThan(installedVersion, installedBuildNumber);
  }

  String get installedDisplayLabel =>
      'v$installedVersion (Build $installedBuildNumber)';

  AppUpdateState copyWith({
    AppUpdateStatus? status,
    String? installedVersion,
    int? installedBuildNumber,
    AppVersionInfo? latestVersion,
    bool clearLatestVersion = false,
    double? downloadProgress,
    int? receivedBytes,
    int? totalBytes,
    String? downloadedApkPath,
    bool clearDownloadedApkPath = false,
    bool? autoCheckEnabled,
    DateTime? lastCheckedAt,
    String? errorMessage,
    bool clearError = false,
    bool? shouldShowStartupPrompt,
  }) {
    return AppUpdateState(
      status: status ?? this.status,
      installedVersion: installedVersion ?? this.installedVersion,
      installedBuildNumber: installedBuildNumber ?? this.installedBuildNumber,
      latestVersion: clearLatestVersion ? null : (latestVersion ?? this.latestVersion),
      downloadProgress: downloadProgress ?? this.downloadProgress,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      totalBytes: totalBytes ?? this.totalBytes,
      downloadedApkPath:
          clearDownloadedApkPath ? null : (downloadedApkPath ?? this.downloadedApkPath),
      autoCheckEnabled: autoCheckEnabled ?? this.autoCheckEnabled,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      shouldShowStartupPrompt:
          shouldShowStartupPrompt ?? this.shouldShowStartupPrompt,
    );
  }
}

final gdriveUpdateServiceProvider = Provider<GdriveUpdateService>((ref) {
  return GdriveUpdateService();
});

final appUpdatePreferencesServiceProvider =
    Provider<AppUpdatePreferencesService>((ref) {
  return AppUpdatePreferencesService();
});

final appInstallerChannelProvider = Provider<AppInstallerChannel>((ref) {
  return MethodChannelAppInstaller();
});

final appUpdateProvider =
    NotifierProvider<AppUpdateNotifier, AppUpdateState>(AppUpdateNotifier.new);

class AppUpdateNotifier extends Notifier<AppUpdateState> {
  bool _initialized = false;
  CancelToken? _activeCancelToken;

  @override
  AppUpdateState build() {
    return const AppUpdateState();
  }

  /// Loads installed version + preferences once per session and checks Google Drive
  /// automatically when [autoCheckEnabled] is `true`.
  Future<void> initializeAndAutoCheck() async {
    if (_initialized) return;
    _initialized = true;

    final installer = ref.read(appInstallerChannelProvider);
    final prefsService = ref.read(appUpdatePreferencesServiceProvider);

    final installed = await installer.getInstalledAppVersion();
    final prefs = await prefsService.load();

    state = state.copyWith(
      installedVersion: installed.version,
      installedBuildNumber: installed.buildNumber,
      autoCheckEnabled: prefs.autoCheckEnabled,
      lastCheckedAt: prefs.lastCheckedAt,
    );

    // Google Drive APK updates are Android-only; skip checks on iOS and Web/PWA.
    if (!installer.isAndroidInAppInstallSupported) {
      return;
    }

    if (prefs.autoCheckEnabled && AppUpdateConfig.isConfigured) {
      await checkForUpdates(isAutoCheck: true);
    }
  }

  /// Queries Google Drive `version.json` and compares against installed version.
  Future<void> checkForUpdates({bool isAutoCheck = false}) async {
    if (state.status == AppUpdateStatus.checking ||
        state.status == AppUpdateStatus.downloading) {
      return;
    }

    final installer = ref.read(appInstallerChannelProvider);
    final installed = await installer.getInstalledAppVersion();

    if (!installer.isAndroidInAppInstallSupported) {
      state = state.copyWith(
        status: AppUpdateStatus.idle,
        installedVersion: installed.version,
        installedBuildNumber: installed.buildNumber,
        clearError: true,
        shouldShowStartupPrompt: false,
      );
      return;
    }

    state = state.copyWith(
      status: AppUpdateStatus.checking,
      installedVersion: installed.version,
      installedBuildNumber: installed.buildNumber,
      clearError: true,
      shouldShowStartupPrompt: false,
    );

    try {
      final service = ref.read(gdriveUpdateServiceProvider);
      final remote = await service.fetchLatestVersion();
      final checkedAt = DateTime.now();

      await ref.read(appUpdatePreferencesServiceProvider).save(
            AppUpdatePreferences(
              autoCheckEnabled: state.autoCheckEnabled,
              lastCheckedAt: checkedAt,
            ),
          );

      if (remote == null) {
        state = state.copyWith(
          status: AppUpdateStatus.upToDate,
          clearLatestVersion: true,
          clearDownloadedApkPath: true,
          lastCheckedAt: checkedAt,
          clearError: true,
          shouldShowStartupPrompt: false,
        );
        return;
      }

      final hasUpdate = remote.isNewerThan(installed.version, installed.buildNumber);
      final versionChanged = state.latestVersion?.version != remote.version ||
          state.latestVersion?.buildNumber != remote.buildNumber;

      state = state.copyWith(
        status: hasUpdate ? AppUpdateStatus.updateAvailable : AppUpdateStatus.upToDate,
        latestVersion: remote,
        clearDownloadedApkPath: versionChanged,
        lastCheckedAt: checkedAt,
        clearError: true,
        shouldShowStartupPrompt: isAutoCheck && hasUpdate,
      );
    } on UpdateException catch (e) {
      // During silent startup checks, don't surface network errors aggressively.
      state = state.copyWith(
        status: isAutoCheck ? AppUpdateStatus.idle : AppUpdateStatus.error,
        errorMessage: isAutoCheck ? null : e.message,
        shouldShowStartupPrompt: false,
      );
    } catch (e) {
      state = state.copyWith(
        status: isAutoCheck ? AppUpdateStatus.idle : AppUpdateStatus.error,
        errorMessage: isAutoCheck ? null : 'Unexpected error checking for updates: $e',
        shouldShowStartupPrompt: false,
      );
    }
  }

  /// Marks the startup dialog prompt as handled so it doesn't re-open repeatedly.
  void consumeStartupPrompt() {
    if (state.shouldShowStartupPrompt) {
      state = state.copyWith(shouldShowStartupPrompt: false);
    }
  }

  /// Downloads the APK on Android and triggers the system package installer,
  /// or launches the Google Drive link in the browser on non-Android platforms.
  Future<void> downloadAndInstallUpdate() async {
    final target = state.latestVersion;
    if (target == null) return;

    final installer = ref.read(appInstallerChannelProvider);

    if (!installer.isAndroidInAppInstallSupported) {
      final fallback = Uri.tryParse(target.resolvedFallbackViewUrl);
      if (fallback != null) {
        await launchUrl(fallback, mode: LaunchMode.externalApplication);
      }
      return;
    }

    // If APK was already downloaded for this version, jump straight to install.
    final existingPath = state.downloadedApkPath;
    if (existingPath != null && await file_cache.localFileExists(existingPath)) {
      await _installDownloadedApk(existingPath);
      return;
    }

    _activeCancelToken?.cancel();
    final cancelToken = CancelToken();
    _activeCancelToken = cancelToken;

    state = state.copyWith(
      status: AppUpdateStatus.downloading,
      downloadProgress: 0,
      receivedBytes: 0,
      totalBytes: 0,
      clearError: true,
    );

    try {
      final service = ref.read(gdriveUpdateServiceProvider);
      final apkPath = await service.downloadApk(
        target,
        cancelToken: cancelToken,
        onProgress: (received, total) {
          final progress = total > 0 ? (received / total).clamp(0.0, 1.0) : 0.0;
          state = state.copyWith(
            status: AppUpdateStatus.downloading,
            downloadProgress: progress,
            receivedBytes: received,
            totalBytes: total,
          );
        },
      );

      _activeCancelToken = null;
      state = state.copyWith(
        downloadedApkPath: apkPath,
        downloadProgress: 1.0,
      );

      await _installDownloadedApk(apkPath);
    } on UpdateException catch (e) {
      _activeCancelToken = null;
      final isCancelled = e.message == 'Download cancelled.';
      state = state.copyWith(
        status: isCancelled ? AppUpdateStatus.updateAvailable : AppUpdateStatus.error,
        downloadProgress: 0,
        errorMessage: isCancelled ? null : e.message,
      );
    } catch (e) {
      _activeCancelToken = null;
      state = state.copyWith(
        status: AppUpdateStatus.error,
        downloadProgress: 0,
        errorMessage: 'Failed to install update: $e',
      );
    }
  }

  Future<void> _installDownloadedApk(String apkPath) async {
    final installer = ref.read(appInstallerChannelProvider);
    final allowed = await installer.canRequestPackageInstalls();
    if (!allowed) {
      state = state.copyWith(
        status: AppUpdateStatus.awaitingPermission,
        downloadedApkPath: apkPath,
        clearError: true,
      );
      return;
    }

    state = state.copyWith(
      status: AppUpdateStatus.readyToInstall,
      downloadedApkPath: apkPath,
      clearError: true,
    );
    await installer.installApk(apkPath);
  }

  Future<void> openInstallPermissionSettings() async {
    await ref.read(appInstallerChannelProvider).openInstallUnknownAppsSettings();
  }

  /// Opens the release APK (if known) or the Google Drive update folder in the browser.
  Future<void> openDriveFallback() async {
    final targetUrl =
        state.latestVersion?.resolvedFallbackViewUrl ?? AppUpdateConfig.driveFolderUrl;
    final uri = Uri.tryParse(targetUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> retryInstallAfterPermission() async {
    final path = state.downloadedApkPath;
    if (path == null || !await file_cache.localFileExists(path)) {
      await downloadAndInstallUpdate();
      return;
    }
    await _installDownloadedApk(path);
  }

  void cancelDownload() {
    _activeCancelToken?.cancel();
    _activeCancelToken = null;
    state = state.copyWith(
      status: state.hasAvailableUpdate
          ? AppUpdateStatus.updateAvailable
          : AppUpdateStatus.idle,
      downloadProgress: 0,
      receivedBytes: 0,
      totalBytes: 0,
      clearError: true,
    );
  }

  Future<void> setAutoCheckEnabled(bool enabled) async {
    state = state.copyWith(autoCheckEnabled: enabled);
    await ref.read(appUpdatePreferencesServiceProvider).save(
          AppUpdatePreferences(
            autoCheckEnabled: enabled,
            lastCheckedAt: state.lastCheckedAt,
          ),
        );
  }
}
