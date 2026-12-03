import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../../core/config/app_update_config.dart';

/// Platform bridge for reading installed version info and invoking Android's
/// package installer for downloaded APKs.
abstract class AppInstallerChannel {
  bool get isAndroidInAppInstallSupported;

  Future<({String version, int buildNumber})> getInstalledAppVersion();

  Future<bool> canRequestPackageInstalls();

  Future<void> openInstallUnknownAppsSettings();

  Future<void> installApk(String filePath);
}

class MethodChannelAppInstaller implements AppInstallerChannel {
  static const MethodChannel _channel =
      MethodChannel('com.example.worship_management/app_updater');

  @override
  bool get isAndroidInAppInstallSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<({String version, int buildNumber})> getInstalledAppVersion() async {
    if (!isAndroidInAppInstallSupported) {
      return (
        version: AppUpdateConfig.fallbackVersion,
        buildNumber: AppUpdateConfig.fallbackBuildNumber,
      );
    }

    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('getPackageInfo');
      if (result != null) {
        final version = (result['versionName'] as String? ?? '').trim();
        final rawCode = result['versionCode'];
        final buildNumber = rawCode is int
            ? rawCode
            : int.tryParse(rawCode?.toString() ?? '') ?? AppUpdateConfig.fallbackBuildNumber;
        if (version.isNotEmpty) {
          return (version: version, buildNumber: buildNumber);
        }
      }
    } catch (e) {
      debugPrint('[MethodChannelAppInstaller] Falling back to config version: $e');
    }

    return (
      version: AppUpdateConfig.fallbackVersion,
      buildNumber: AppUpdateConfig.fallbackBuildNumber,
    );
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    if (!isAndroidInAppInstallSupported) return false;
    final allowed = await _channel.invokeMethod<bool>('canRequestPackageInstalls');
    return allowed ?? false;
  }

  @override
  Future<void> openInstallUnknownAppsSettings() async {
    if (!isAndroidInAppInstallSupported) return;
    await _channel.invokeMethod<void>('openInstallUnknownAppsSettings');
  }

  @override
  Future<void> installApk(String filePath) async {
    if (!isAndroidInAppInstallSupported) return;
    await _channel.invokeMethod<void>('installApk', {'filePath': filePath});
  }
}
