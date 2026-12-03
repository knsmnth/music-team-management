import 'package:dio/dio.dart';
import '../../domain/entities/app_version_info.dart';
import 'gdrive_update_base.dart';

/// Web stub for [GdriveUpdateService] without `dart:io` dependencies.
class GdriveUpdateService extends GdriveUpdateBase {
  GdriveUpdateService({super.dio});

  static List<DriveFolderEntry> parseEmbeddedFolderHtml(String html) =>
      GdriveUpdateBase.parseEmbeddedFolderHtml(html);

  static String extractConfirmUrlFromHtml(String html, String fileId) =>
      GdriveUpdateBase.extractConfirmUrlFromHtml(html, fileId);

  static bool isValidApkHeader(List<int> bytes) =>
      GdriveUpdateBase.isValidApkHeader(bytes);

  Future<String> downloadApk(
    AppVersionInfo versionInfo, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
    Object? targetDirectory,
  }) async {
    throw UnsupportedError('APK download is only supported on Android.');
  }
}
