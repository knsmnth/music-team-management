import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/config/app_update_config.dart';
import 'package:worship_management/features/app_update/data/services/gdrive_update_service.dart';
import 'package:worship_management/features/app_update/domain/entities/app_version_info.dart';

void main() {
  group('AppVersionInfo Tests', () {
    test('fromJson parses camelCase and snake_case fields cleanly', () {
      final info = AppVersionInfo.fromJson(const {
        'version': '1.2.0',
        'build_number': '14',
        'apk_file_id': 'abc123FileId',
        'release_notes': 'Bug fixes',
        'force_update': true,
      });

      expect(info.version, '1.2.0');
      expect(info.buildNumber, 14);
      expect(info.apkFileId, 'abc123FileId');
      expect(info.releaseNotes, 'Bug fixes');
      expect(info.forceUpdate, isTrue);
      expect(
        info.resolvedDownloadUrl,
        'https://drive.usercontent.google.com/download?id=abc123FileId&export=download&confirm=t',
      );
      expect(
        info.resolvedFallbackViewUrl,
        'https://drive.google.com/file/d/abc123FileId/view',
      );
    });

    test('isNewerThan compares semantic versions and build numbers accurately', () {
      const base = AppVersionInfo(
        version: '1.0.0',
        buildNumber: 1,
        apkFileId: 'id',
      );
      expect(base.isNewerThan('1.0.0', 1), isFalse);
      expect(base.isNewerThan('1.0.0', 2), isFalse);

      const patchBump = AppVersionInfo(
        version: '1.0.1',
        buildNumber: 2,
        apkFileId: 'id',
      );
      expect(patchBump.isNewerThan('1.0.0', 1), isTrue);
      expect(patchBump.isNewerThan('1.0.1', 2), isFalse);

      const multiDigitMinor = AppVersionInfo(
        version: '1.10.0',
        buildNumber: 10,
        apkFileId: 'id',
      );
      expect(multiDigitMinor.isNewerThan('1.2.0', 99), isTrue);

      const buildBumpOnly = AppVersionInfo(
        version: '1.0.0',
        buildNumber: 2,
        apkFileId: 'id',
      );
      expect(buildBumpOnly.isNewerThan('1.0.0', 1), isTrue);

      const olderVersionHigherBuild = AppVersionInfo(
        version: '1.0.0',
        buildNumber: 10,
        apkFileId: 'id',
      );
      expect(olderVersionHigherBuild.isNewerThan('1.0.1', 1), isFalse);
    });
  });

  group('GdriveUpdateService Tests', () {
    test('extractConfirmUrlFromHtml extracts form action and hidden inputs', () {
      const html = '''
        <html><body>
          <form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
            <input type="hidden" name="id" value="APK_123">
            <input type="hidden" name="export" value="download">
            <input type="hidden" name="confirm" value="t">
            <input type="hidden" name="uuid" value="uuid-999">
          </form>
        </body></html>
      ''';

      final url = GdriveUpdateService.extractConfirmUrlFromHtml(html, 'APK_123');
      final uri = Uri.parse(url);
      expect(uri.host, 'drive.usercontent.google.com');
      expect(uri.queryParameters['id'], 'APK_123');
      expect(uri.queryParameters['export'], 'download');
      expect(uri.queryParameters['confirm'], 't');
      expect(uri.queryParameters['uuid'], 'uuid-999');
    });

    test('isValidApkHeader validates ZIP/APK PK magic bytes', () {
      expect(GdriveUpdateService.isValidApkHeader([0x50, 0x4B, 0x03, 0x04]), isTrue);
      expect(GdriveUpdateService.isValidApkHeader(utf8.encode('<!DOCTYPE html>')), isFalse);
      expect(GdriveUpdateService.isValidApkHeader([0x50, 0x4B]), isFalse);
    });

    test('fetchLatestVersion parses valid Google Drive manifest JSON', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: jsonEncode({
                  'version': '1.0.2',
                  'buildNumber': 3,
                  'apkFileId': 'FILE_XYZ',
                  'releaseNotes': '- Improved sync',
                  'forceUpdate': false,
                }),
              ),
            );
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      final info = await service.fetchLatestVersion(fileIdOverride: 'MANIFEST_123');

      expect(info, isNotNull);
      expect(info!.version, '1.0.2');
      expect(info.buildNumber, 3);
      expect(info.apkFileId, 'FILE_XYZ');
      expect(info.releaseNotes, '- Improved sync');
    });

    test('tryFromApkFileName parses versioned APK filenames cleanly', () {
      final v1 = AppVersionInfo.tryFromApkFileName('bansay-v1.0.1+2.apk', 'id1');
      expect(v1, isNotNull);
      expect(v1!.version, '1.0.1');
      expect(v1.buildNumber, 2);
      expect(v1.apkFileId, 'id1');

      final v2 = AppVersionInfo.tryFromApkFileName('Bansay_1.2.0_14.apk', 'id2');
      expect(v2, isNotNull);
      expect(v2!.version, '1.2.0');
      expect(v2.buildNumber, 14);

      expect(AppVersionInfo.tryFromApkFileName('version.json', 'id3'), isNull);
    });

    test('parseEmbeddedFolderHtml extracts Drive file IDs and titles', () {
      const folderHtml = '''
        <div class="flip-entries">
          <div class="flip-entry" id="entry-FILE_MANIFEST">
            <a href="https://drive.google.com/file/d/FILE_MANIFEST/view">
              <div class="flip-entry-title">version.json</div>
            </a>
          </div>
          <div class="flip-entry" id="entry-FILE_APK_2">
            <a href="https://drive.google.com/file/d/FILE_APK_2/view">
              <div class="flip-entry-title">bansay-v1.0.2+3.apk</div>
            </a>
          </div>
        </div>
      ''';

      final entries = GdriveUpdateService.parseEmbeddedFolderHtml(folderHtml);
      expect(entries, hasLength(2));
      expect(entries[0].fileId, 'FILE_MANIFEST');
      expect(entries[0].name, 'version.json');
      expect(entries[1].fileId, 'FILE_APK_2');
      expect(entries[1].name, 'bansay-v1.0.2+3.apk');
    });

    test('fetchLatestVersion discovers version.json in folder and auto-resolves APK', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            if (options.uri.path.contains('embeddedfolderview')) {
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: '''
                    <div class="flip-entries">
                      <div class="flip-entry" id="entry-MANIFEST_IN_FOLDER">
                        <div class="flip-entry-title">version.json</div>
                      </div>
                      <div class="flip-entry" id="entry-APK_IN_FOLDER">
                        <div class="flip-entry-title">bansay-v1.0.4+6.apk</div>
                      </div>
                    </div>
                  ''',
                ),
              );
              return;
            }
            expect(options.uri.queryParameters['id'], 'MANIFEST_IN_FOLDER');
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: jsonEncode({
                  'version': '1.0.4',
                  'buildNumber': 6,
                  'apkFileName': 'bansay-v1.0.4+6.apk',
                  'releaseNotes': '- Folder discovery works',
                }),
              ),
            );
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      final info = await service.fetchLatestVersion(
        fileIdOverride: '',
        folderIdOverride: AppUpdateConfig.driveFolderId,
      );

      expect(info, isNotNull);
      expect(info!.version, '1.0.4');
      expect(info.buildNumber, 6);
      expect(info.apkFileId, 'APK_IN_FOLDER');
    });

    test('fetchLatestVersion falls back to highest versioned APK when version.json is absent', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: '''
                  <div class="flip-entries">
                    <div class="flip-entry" id="entry-APK_OLD">
                      <div class="flip-entry-title">bansay-v1.0.1+2.apk</div>
                    </div>
                    <div class="flip-entry" id="entry-APK_NEW">
                      <div class="flip-entry-title">bansay-v1.0.5+8.apk</div>
                    </div>
                  </div>
                ''',
              ),
            );
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      final info = await service.fetchLatestVersion(
        fileIdOverride: '',
        folderIdOverride: 'FOLDER_123',
      );

      expect(info, isNotNull);
      expect(info!.version, '1.0.5');
      expect(info.buildNumber, 8);
      expect(info.apkFileId, 'APK_NEW');
    });

    test('fetchLatestVersion returns null for empty public Drive folder', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: '<html><body><div class="flip-entries"></div></body></html>',
              ),
            );
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      final info = await service.fetchLatestVersion(
        fileIdOverride: '',
        folderIdOverride: AppUpdateConfig.driveFolderId,
      );

      expect(info, isNull);
    });

    test('fetchLatestVersion rejects HTML sharing error pages', () async {
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: '<!DOCTYPE html><html>Sign in to Google Drive</html>',
              ),
            );
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      expect(
        () => service.fetchLatestVersion(fileIdOverride: 'PRIVATE_FILE'),
        throwsA(
          isA<UpdateException>().having(
            (e) => e.message,
            'message',
            contains('Anyone with the link'),
          ),
        ),
      );
    });

    test('fetchLatestVersion throws clear error when unconfigured', () async {
      final service = GdriveUpdateService(dio: Dio());
      expect(
        () => service.fetchLatestVersion(
          fileIdOverride: '',
          folderIdOverride: '',
        ),
        throwsA(isA<UpdateException>()),
      );
    });

    test('downloadApk handles Drive HTML confirmation interstitial and saves APK', () async {
      final tempDir = await Directory.systemTemp.createTemp('gdrive_apk_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      var requestCount = 0;
      final dio = Dio();
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            requestCount++;
            if (requestCount == 1) {
              const html = '''
                <html><body>
                  <form id="download-form" action="https://drive.usercontent.google.com/download" method="get">
                    <input type="hidden" name="id" value="APK_FILE_1">
                    <input type="hidden" name="confirm" value="confirmed_tok">
                  </form>
                </body></html>
              ''';
              handler.resolve(
                Response<ResponseBody>(
                  requestOptions: options,
                  statusCode: 200,
                  headers: Headers.fromMap({
                    Headers.contentTypeHeader: ['text/html; charset=utf-8'],
                  }),
                  data: ResponseBody.fromString(html, 200),
                ),
              );
            } else {
              expect(options.uri.queryParameters['confirm'], 'confirmed_tok');
              final fakeApkBytes = [0x50, 0x4B, 0x03, 0x04, 0x14, 0x00, 0x00];
              handler.resolve(
                Response<ResponseBody>(
                  requestOptions: options,
                  statusCode: 200,
                  headers: Headers.fromMap({
                    Headers.contentTypeHeader: ['application/vnd.android.package-archive'],
                  }),
                  data: ResponseBody.fromBytes(fakeApkBytes, 200),
                ),
              );
            }
          },
        ),
      );

      final service = GdriveUpdateService(dio: dio);
      const versionInfo = AppVersionInfo(
        version: '1.0.1',
        buildNumber: 2,
        apkFileId: 'APK_FILE_1',
      );

      final path = await service.downloadApk(
        versionInfo,
        targetDirectory: tempDir,
        onProgress: (_, __) {},
      );

      expect(requestCount, 2);
      expect(File(path).existsSync(), isTrue);
      final savedBytes = await File(path).readAsBytes();
      expect(GdriveUpdateService.isValidApkHeader(savedBytes), isTrue);
    });
  });
}
