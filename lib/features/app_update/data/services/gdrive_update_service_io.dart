import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../../domain/entities/app_version_info.dart';
import 'gdrive_update_base.dart';

/// Handles scanning the public Google Drive folder (`version.json` + `.apk`
/// fallback) and downloading APKs from Google Drive on native platforms.
class GdriveUpdateService extends GdriveUpdateBase {
  GdriveUpdateService({super.dio});

  static List<DriveFolderEntry> parseEmbeddedFolderHtml(String html) =>
      GdriveUpdateBase.parseEmbeddedFolderHtml(html);

  static String extractConfirmUrlFromHtml(String html, String fileId) =>
      GdriveUpdateBase.extractConfirmUrlFromHtml(html, fileId);

  static bool isValidApkHeader(List<int> bytes) =>
      GdriveUpdateBase.isValidApkHeader(bytes);

  /// Downloads the APK for [versionInfo] to a temporary file and returns its path.
  ///
  /// Automatically handles Google Drive's large-file virus-scan HTML confirmation
  /// page if returned instead of the binary stream.
  Future<String> downloadApk(
    AppVersionInfo versionInfo, {
    required void Function(int received, int total) onProgress,
    CancelToken? cancelToken,
    Object? targetDirectory,
  }) async {
    final downloadUrl = versionInfo.resolvedDownloadUrl;
    if (downloadUrl.isEmpty) {
      throw const UpdateException('No APK download URL available for this release.');
    }

    final dir = (targetDirectory is Directory ? targetDirectory : null) ??
        await getTemporaryDirectory();
    final safeVersion = versionInfo.version.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final finalPath = '${dir.path}/bansay_update_${safeVersion}_${versionInfo.buildNumber}.apk';
    final partPath = '$finalPath.part';

    final partFile = File(partPath);
    if (await partFile.exists()) {
      await partFile.delete();
    }

    try {
      var response = await dio.download(
        downloadUrl,
        partPath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(responseType: ResponseType.stream),
      );

      final contentType = (response.headers.value(Headers.contentTypeHeader) ?? '').toLowerCase();
      final looksLikeHtml = contentType.contains('text/html') || !await _fileHasApkHeader(partFile);

      if (looksLikeHtml && versionInfo.apkFileId.isNotEmpty) {
        final html = await partFile.readAsString();
        final confirmUrl = extractConfirmUrlFromHtml(html, versionInfo.apkFileId);
        await partFile.delete();

        response = await dio.download(
          confirmUrl,
          partPath,
          cancelToken: cancelToken,
          onReceiveProgress: onProgress,
          options: Options(responseType: ResponseType.stream),
        );
      }

      if (!await _fileHasApkHeader(partFile)) {
        if (await partFile.exists()) await partFile.delete();
        throw const UpdateException(
          'Downloaded file is not a valid APK. Ensure the Drive APK file is shared publicly.',
        );
      }

      final finalFile = File(finalPath);
      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(finalPath);
      return finalPath;
    } on DioException catch (e) {
      if (await partFile.exists()) await partFile.delete();
      if (CancelToken.isCancel(e)) {
        throw const UpdateException('Download cancelled.');
      }
      throw UpdateException('Failed to download update: ${e.message ?? 'network error'}');
    } catch (e) {
      if (await partFile.exists()) await partFile.delete();
      rethrow;
    }
  }

  Future<bool> _fileHasApkHeader(File file) async {
    if (!await file.exists()) return false;
    final length = await file.length();
    if (length < 4) return false;
    final raf = await file.open();
    try {
      final header = await raf.read(4);
      return isValidApkHeader(header);
    } finally {
      await raf.close();
    }
  }
}
