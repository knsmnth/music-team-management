import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:worship_management/features/auth/domain/entities/auth_registration_result.dart';
import 'package:worship_management/features/auth/domain/entities/auth_session_event.dart';
import 'package:worship_management/features/auth/domain/repositories/auth_repository.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/main.dart';

class MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _MockHttpClientRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientResponse implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => _transparentPixel.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_transparentPixel]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final List<int> _transparentPixel = [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
];

class MockSmokeAuthRepository implements AuthRepository {
  @override
  Stream<AuthSessionEvent> get authEvents => const Stream.empty();

  @override
  Future<UserProfile> login({required String email, required String password}) async {
    return const UserProfile(
      id: 'test',
      name: 'Test',
      email: 'test@church.org',
      roles: {},
    );
  }

  @override
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    return AuthRegistrationResult(
      user: UserProfile(
        id: 'test',
        name: name,
        email: email,
        roles: const {},
      ),
    );
  }

  @override
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  }) async {}

  @override
  Future<void> sendPasswordResetEmail({required String email, String? redirectTo}) async {}

  @override
  Future<UserProfile> updatePassword({required String newPassword}) async {
    return const UserProfile(
      id: 'test',
      name: 'Test',
      email: 'test@church.org',
      roles: {},
    );
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {}

  @override
  Future<void> verifyAuthTokenHash({required String tokenHash, required String type}) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<UserProfile?> getCurrentUser() async => null;
}

class TestAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key.endsWith('.bin') || key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, dynamic>{})!;
    }
    if (key.endsWith('.json')) {
      final bytes = utf8.encode('{}');
      return ByteData.view(Uint8List.fromList(bytes).buffer);
    }
    return ByteData.view(Uint8List.fromList(_transparentPixel).buffer);
  }

  @override
  Future<T> loadStructuredBinaryData<T>(String key, FutureOr<T> Function(ByteData data) parser) async {
    if (key == 'AssetManifest.bin' || key.endsWith('.bin')) {
      final data = const StandardMessageCodec().encodeMessage(<String, dynamic>{})!;
      return parser(data);
    }
    return super.loadStructuredBinaryData(key, parser);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
  });

  testWidgets('App loads successfully smoke test', (WidgetTester tester) async {
    tester.binding.defaultBinaryMessenger.setMockMessageHandler('flutter/assets', (ByteData? message) async {
      if (message == null) return null;
      final key = utf8.decode(message.buffer.asUint8List(message.offsetInBytes, message.lengthInBytes));
      if (key == 'AssetManifest.bin' || key.endsWith('.bin')) {
        return const StandardMessageCodec().encodeMessage(<String, dynamic>{});
      }
      if (key.endsWith('.json')) {
        final bytes = utf8.encode('{}');
        return ByteData.view(Uint8List.fromList(bytes).buffer);
      }
      return ByteData.view(Uint8List.fromList(_transparentPixel).buffer);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(MockSmokeAuthRepository()),
        ],
        child: const WorshipManagementApp(),
      ),
    );

    expect(find.byType(WorshipManagementApp), findsOneWidget);
  });
}
