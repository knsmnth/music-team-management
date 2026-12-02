import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/auth/domain/repositories/auth_repository.dart';
import 'package:worship_management/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:worship_management/features/auth/presentation/login_screen.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';

class MockAuthRepository implements AuthRepository {
  UserProfile? currentUser;
  bool shouldFail = false;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    if (shouldFail || password == 'wrongpass') {
      throw Exception('Invalid email or password');
    }

    if (email == 'alex@church.org') {
      currentUser = UserProfile(
        id: 'user_md_01',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.musicDirector, TeamRole.worshipLeader, TeamRole.acousticGuitarist},
      );
      return currentUser!;
    }

    currentUser = UserProfile(
      id: 'user_gen',
      name: 'User',
      email: email,
      roles: {TeamRole.singer},
    );
    return currentUser!;
  }

  @override
  Future<UserProfile> register({
    required String name,
    required String email,
    required String password,
  }) async {
    if (shouldFail || password.length < 6) {
      throw Exception('Registration failed: invalid input');
    }

    currentUser = UserProfile(
      id: 'user_reg_01',
      name: name,
      email: email,
      roles: const {},
    );
    return currentUser!;
  }

  @override
  Future<void> logout() async {
    currentUser = null;
  }

  @override
  Future<UserProfile?> getCurrentUser() async {
    return currentUser;
  }
}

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

class TestAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, dynamic>{})!;
    }
    if (key.endsWith('.json')) {
      final bytes = utf8.encode('{}');
      return ByteData.view(Uint8List.fromList(bytes).buffer);
    }
    return ByteData.view(Uint8List.fromList(_transparentPixel).buffer);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() {
    HttpOverrides.global = MockHttpOverrides();
  });

  group('Auth Domain Entities & Parsing', () {
    test('TeamRole.fromString correctly maps role strings', () {
      expect(TeamRole.fromString('musicDirector'), TeamRole.musicDirector);
      expect(TeamRole.fromString('worshipLeader'), TeamRole.worshipLeader);
      expect(TeamRole.fromString('singer'), TeamRole.singer);
      expect(TeamRole.fromString('drummer'), TeamRole.drummer);
      expect(TeamRole.fromString(null), isNull);
      expect(TeamRole.fromString(''), isNull);
      expect(TeamRole.fromString('customRole')!.isCustom, isTrue);
    });

    test('UserProfile.fromJson parses Supabase profiles table payload', () {
      final json = {
        'id': '17609b5d-9e99-4b8a-a816-022ccabf193f',
        'name': 'Pastor Alex',
        'email': 'alex@church.org',
        'roles': ['musicDirector', 'worshipLeader', 'acousticGuitarist'],
        'profile_image_url': 'https://example.com/alex.jpg',
      };

      final profile = UserProfile.fromJson(json);
      expect(profile.id, '17609b5d-9e99-4b8a-a816-022ccabf193f');
      expect(profile.name, 'Pastor Alex');
      expect(profile.email, 'alex@church.org');
      expect(profile.isMusicDirector, isTrue);
      expect(profile.isWorshipLeader, isTrue);
      expect(profile.roles.contains(TeamRole.acousticGuitarist), isTrue);
      expect(profile.profileImageUrl, 'https://example.com/alex.jpg');
    });
  });

  group('AuthNotifier & Login Flow', () {
    test('Successful login updates state with UserProfile', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );

      expect(container.read(authProvider), isNull);

      final success = await container.read(authProvider.notifier).login(
            email: 'alex@church.org',
            password: 'alex123',
          );

      expect(success, isTrue);
      final user = container.read(authProvider);
      expect(user, isNotNull);
      expect(user!.email, 'alex@church.org');
      expect(user.isMusicDirector, isTrue);
      expect(container.read(authErrorProvider), isNull);
    });

    test('Failed login records error message', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );

      final success = await container.read(authProvider.notifier).login(
            email: 'alex@church.org',
            password: 'wrongpass',
          );

      expect(success, isFalse);
      expect(container.read(authProvider), isNull);
      expect(container.read(authErrorProvider), isNotNull);
    });

    test('Successful register updates state with new UserProfile', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );

      expect(container.read(authProvider), isNull);

      final success = await container.read(authProvider.notifier).register(
            name: 'New Member',
            email: 'new@church.org',
            password: 'password123',
          );

      expect(success, isTrue);
      final user = container.read(authProvider);
      expect(user, isNotNull);
      expect(user!.name, 'New Member');
      expect(user.email, 'new@church.org');
      expect(user.id, 'user_reg_01');
      expect(container.read(authErrorProvider), isNull);
    });

    test('Failed register records error message', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );

      final success = await container.read(authProvider.notifier).register(
            name: 'New Member',
            email: 'new@church.org',
            password: '123', // less than 6
          );

      expect(success, isFalse);
      expect(container.read(authProvider), isNull);
      expect(container.read(authErrorProvider), isNotNull);
    });
  });
}
