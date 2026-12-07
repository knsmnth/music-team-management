import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/errors/failures.dart';
import 'package:worship_management/core/router/app_router.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/auth/domain/entities/auth_callback_info.dart';
import 'package:worship_management/features/auth/domain/entities/auth_registration_result.dart';
import 'package:worship_management/features/auth/domain/entities/auth_session_event.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/auth/domain/repositories/auth_repository.dart';
import 'package:worship_management/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:worship_management/features/auth/presentation/auth_callback_screen.dart';
import 'package:worship_management/features/auth/presentation/login_screen.dart';
import 'package:worship_management/features/auth/presentation/register_screen.dart';
import 'package:worship_management/features/auth/presentation/reset_password_screen.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';

class MockAuthRepository implements AuthRepository {
  UserProfile? currentUser;
  bool shouldFail = false;
  bool requireEmailConfirmationOnRegister = false;
  String? lastRegisterRedirectTo;
  String? lastResentEmail;
  String? lastResetEmail;
  String? lastResetRedirectTo;
  String? lastUpdatedPassword;
  String? lastChangedCurrentPassword;
  String? lastChangedNewPassword;
  String? lastVerifiedTokenHash;
  String? lastVerifiedOtpType;
  int verifyTokenHashCalls = 0;
  final StreamController<AuthSessionEvent> _authEventsController =
      StreamController<AuthSessionEvent>.broadcast();

  void emitAuthEvent(AuthSessionEvent event) {
    _authEventsController.add(event);
  }

  Future<void> dispose() => _authEventsController.close();

  @override
  Stream<AuthSessionEvent> get authEvents => _authEventsController.stream;

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
  }) async {
    if (shouldFail || password == 'wrongpass') {
      throw const ServerFailure('Invalid email or password');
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
  Future<AuthRegistrationResult> register({
    required String name,
    required String email,
    required String password,
    String? emailRedirectTo,
  }) async {
    if (shouldFail || password.length < 6) {
      throw const ServerFailure('Registration failed: invalid input');
    }

    lastRegisterRedirectTo = emailRedirectTo;
    final profile = UserProfile(
      id: 'user_reg_01',
      name: name,
      email: email,
      roles: const {},
    );
    if (!requireEmailConfirmationOnRegister) {
      currentUser = profile;
    }
    return AuthRegistrationResult(
      user: profile,
      requiresEmailConfirmation: requireEmailConfirmationOnRegister,
    );
  }

  @override
  Future<void> resendSignupConfirmationEmail({
    required String email,
    String? emailRedirectTo,
  }) async {
    if (shouldFail) {
      throw const ServerFailure('Rate limit exceeded');
    }
    lastResentEmail = email;
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    String? redirectTo,
  }) async {
    if (shouldFail) {
      throw const ServerFailure('Rate limit exceeded');
    }
    lastResetEmail = email;
    lastResetRedirectTo = redirectTo;
  }

  @override
  Future<UserProfile> updatePassword({
    required String newPassword,
  }) async {
    if (shouldFail) {
      throw const ServerFailure('New password should be different from the old password.');
    }
    lastUpdatedPassword = newPassword;
    currentUser ??= UserProfile(
      id: 'user_recovery_01',
      name: 'Recovered Member',
      email: 'member@church.org',
      roles: {TeamRole.singer},
    );
    return currentUser!;
  }

  @override
  Future<void> changePassword({
    required String email,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (shouldFail || currentPassword == 'wrongpass') {
      throw const ServerFailure('Current password is incorrect.');
    }
    lastChangedCurrentPassword = currentPassword;
    lastChangedNewPassword = newPassword;
  }

  @override
  Future<void> verifyAuthTokenHash({
    required String tokenHash,
    required String type,
  }) async {
    verifyTokenHashCalls++;
    if (shouldFail) {
      throw const ServerFailure('This link has expired or has already been used.');
    }
    lastVerifiedTokenHash = tokenHash;
    lastVerifiedOtpType = type;
    currentUser ??= UserProfile(
      id: 'user_verified_01',
      name: 'Verified Member',
      email: 'verified@church.org',
      roles: {TeamRole.singer},
    );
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

  group('AuthCallbackInfo URI Parsing', () {
    test('detects implicit recovery fragment parameters', () {
      final uri = Uri.parse(
        'https://music-team-management.vercel.app/#access_token=abc&refresh_token=def&type=recovery',
      );
      final info = AuthCallbackInfo.fromUri(uri);
      expect(info.isRecoveryHint, isTrue);
      expect(info.hasAuthPayload, isTrue);
      expect(info.errorMessage, isNull);
    });

    test('detects PKCE code query parameters', () {
      final uri = Uri.parse(
        'https://music-team-management.vercel.app/auth/callback?code=pkce-code-123',
      );
      final info = AuthCallbackInfo.fromUri(uri);
      expect(info.hasAuthPayload, isTrue);
      expect(info.isRecoveryHint, isFalse);
      expect(info.errorMessage, isNull);
    });

    test('detects token_hash and otp type query parameters', () {
      final uri = Uri.parse(
        'https://music-team-management.vercel.app/auth/callback?token_hash=th_999&type=recovery',
      );
      final info = AuthCallbackInfo.fromUri(uri);
      expect(info.hasTokenHash, isTrue);
      expect(info.tokenHash, 'th_999');
      expect(info.otpType, 'recovery');
      expect(info.isRecoveryHint, isTrue);
    });

    test('maps expired OTP hash errors to friendly message', () {
      final uri = Uri.parse(
        'https://music-team-management.vercel.app/#error=access_denied&error_code=otp_expired&error_description=Email+link+is+invalid+or+has+expired',
      );
      final info = AuthCallbackInfo.fromUri(uri);
      expect(info.hasAuthPayload, isTrue);
      expect(info.errorMessage, isNotNull);
      expect(info.errorMessage!.toLowerCase(), contains('expired'));
    });
  });

  group('Password Recovery, Magic Link & Change Password Flows', () {
    test('passwordRecovery event enables recovery mode and completePasswordRecovery signs user in cleanly', () async {
      final mockRepo = MockAuthRepository()
        ..currentUser = UserProfile(
          id: 'user_rec_1',
          name: 'Worship Member',
          email: 'member@church.org',
          roles: {TeamRole.singer},
        );
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      // Trigger provider initialization & subscription
      container.read(authProvider);

      mockRepo.emitAuthEvent(const AuthSessionEvent.passwordRecovery());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(container.read(passwordRecoveryModeProvider), isTrue);
      expect(container.read(authProvider)?.email, 'member@church.org');

      final err = await container
          .read(authProvider.notifier)
          .completePasswordRecovery(newPassword: 'newSecurePassword123');

      expect(err, isNull);
      expect(mockRepo.lastUpdatedPassword, 'newSecurePassword123');
      expect(container.read(passwordRecoveryModeProvider), isFalse);
      expect(container.read(authProvider)?.email, 'member@church.org');
    });

    test('magic link signedIn event hydrates user profile without entering recovery mode', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      container.read(authProvider);
      expect(container.read(authProvider), isNull);

      mockRepo.currentUser = UserProfile(
        id: 'magic_user_1',
        name: 'Magic User',
        email: 'magic@church.org',
        roles: {TeamRole.singer},
      );
      mockRepo.emitAuthEvent(const AuthSessionEvent.signedIn());
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(container.read(authProvider)?.email, 'magic@church.org');
      expect(container.read(passwordRecoveryModeProvider), isFalse);
    });

    test('authError stream event populates authCallbackErrorProvider', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      container.read(authProvider);
      mockRepo.emitAuthEvent(
        const AuthSessionEvent.authError('This link has expired.'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(container.read(authCallbackErrorProvider), 'This link has expired.');
    });

    test('sendPasswordResetEmail passes redirect URL to repository', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      final err = await container
          .read(authProvider.notifier)
          .sendPasswordResetEmail('alex@church.org');

      expect(err, isNull);
      expect(mockRepo.lastResetEmail, 'alex@church.org');
      expect(mockRepo.lastResetRedirectTo, isNotNull);
      expect(mockRepo.lastResetRedirectTo!, contains('/auth/callback'));
    });

    test('changePassword validates current password and guards local demo admin', () async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      await container.read(authProvider.notifier).login(
            email: 'alex@church.org',
            password: 'alex123',
          );

      final wrongErr = await container.read(authProvider.notifier).changePassword(
            currentPassword: 'wrongpass',
            newPassword: 'brandNewPassword1',
          );
      expect(wrongErr, 'Current password is incorrect.');

      final okErr = await container.read(authProvider.notifier).changePassword(
            currentPassword: 'alex123',
            newPassword: 'brandNewPassword1',
          );
      expect(okErr, isNull);
      expect(mockRepo.lastChangedNewPassword, 'brandNewPassword1');

      // Local preset admin should return a clear explanation
      await container.read(authProvider.notifier).loginAsAdmin();
      final adminErr = await container.read(authProvider.notifier).changePassword(
            currentPassword: 'any',
            newPassword: 'brandNewPassword2',
          );
      expect(adminErr, isNotNull);
      expect(adminErr!.toLowerCase(), contains('demo admin'));
    });
  });

  group('Router & Recovery UI Widgets', () {
    testWidgets('GoRouter gracefully recovers from unknown location (/sb) and forces /reset-password in recovery mode', (tester) async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      final router = container.read(goRouterProvider);

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: TestAssetBundle(),
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Navigating to an unknown path like /sb should not render raw GoException error text
      router.go('/sb');
      await tester.pumpAndSettle();
      expect(find.textContaining('GoException'), findsNothing);
      expect(find.text('Page Not Found'), findsNothing);

      // Entering recovery mode should route directly to ResetPasswordScreen
      mockRepo.currentUser = UserProfile(
        id: 'u1',
        name: 'Member',
        email: 'member@church.org',
        roles: {TeamRole.singer},
      );
      mockRepo.emitAuthEvent(const AuthSessionEvent.passwordRecovery());
      await tester.pumpAndSettle();

      expect(find.byType(ResetPasswordScreen), findsOneWidget);
      expect(find.text('Set New Password'), findsOneWidget);
    });

    testWidgets('AuthCallbackScreen displays friendly error state for expired link', (tester) async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: TestAssetBundle(),
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: AuthCallbackScreen(
                uri: Uri.parse(
                  'https://music-team-management.vercel.app/auth/callback?error=access_denied&error_code=otp_expired',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Link Expired or Invalid'), findsOneWidget);
      expect(find.text('Request New Reset Link'), findsOneWidget);
      expect(find.text('Back to Sign In'), findsOneWidget);
    });

    testWidgets('LoginScreen Forgot Password opens dialog and sends recovery email', (tester) async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: TestAssetBundle(),
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const LoginScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter email on login form, then tap Forgot password?
      await tester.enterText(find.byType(TextFormField).first, 'alex@church.org');
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(find.text('Reset Password'), findsOneWidget);
      expect(find.text('Send Reset Link'), findsOneWidget);

      await tester.tap(find.text('Send Reset Link'));
      await tester.pumpAndSettle();

      expect(mockRepo.lastResetEmail, 'alex@church.org');
      expect(find.textContaining('Password reset link sent to alex@church.org'), findsOneWidget);
    });

    test('register with email confirmation required records pending email without signing in', () async {
      final mockRepo = MockAuthRepository()..requireEmailConfirmationOnRegister = true;
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      final ok = await container.read(authProvider.notifier).register(
            name: 'New Singer',
            email: 'singer@church.org',
            password: 'password123',
          );

      expect(ok, isTrue);
      expect(container.read(authProvider), isNull);
      expect(container.read(pendingConfirmationEmailProvider), 'singer@church.org');
      expect(mockRepo.lastRegisterRedirectTo, contains('/auth/callback'));

      final resendErr = await container
          .read(authProvider.notifier)
          .resendSignupConfirmationEmail('singer@church.org');
      expect(resendErr, isNull);
      expect(mockRepo.lastResentEmail, 'singer@church.org');
    });

    testWidgets('AuthCallbackScreen requires 1-tap confirmation for token_hash signup and shows success card', (tester) async {
      final mockRepo = MockAuthRepository();
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: TestAssetBundle(),
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: AuthCallbackScreen(
                uri: Uri.parse(
                  'https://music-team-management.vercel.app/auth/callback?token_hash=signup_hash_123&type=signup',
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Scanner-proof: verifyOTP must NOT be called until the human taps the button
      expect(mockRepo.verifyTokenHashCalls, 0);
      expect(find.text('Confirm Your Email'), findsOneWidget);
      expect(find.text('Confirm Email Address'), findsOneWidget);

      await tester.tap(find.text('Confirm Email Address'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      expect(mockRepo.verifyTokenHashCalls, 1);
      expect(mockRepo.lastVerifiedTokenHash, 'signup_hash_123');
      expect(mockRepo.lastVerifiedOtpType, 'signup');
      expect(find.text('Email Confirmed!'), findsOneWidget);
      expect(find.text('Continue to Bansay'), findsOneWidget);
    });

    testWidgets('RegisterScreen displays Check Your Email state when confirmation is pending', (tester) async {
      final mockRepo = MockAuthRepository()..requireEmailConfirmationOnRegister = true;
      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(() async {
        await mockRepo.dispose();
        container.dispose();
      });

      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: TestAssetBundle(),
          child: UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const RegisterScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      container.read(pendingConfirmationEmailProvider.notifier).state = 'newmember@church.org';
      await tester.pumpAndSettle();

      expect(find.text('Check Your Email'), findsOneWidget);
      expect(find.textContaining('newmember@church.org'), findsOneWidget);
      expect(find.text('Go to Sign In'), findsOneWidget);
      expect(find.text('Resend Confirmation Email'), findsOneWidget);
    });
  });
}
