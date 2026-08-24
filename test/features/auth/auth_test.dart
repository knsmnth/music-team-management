import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
      currentUser = const UserProfile(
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
      roles: const {TeamRole.singer},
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

void main() {
  group('Auth Domain Entities & Parsing', () {
    test('TeamRole.fromString correctly maps role strings', () {
      expect(TeamRole.fromString('musicDirector'), TeamRole.musicDirector);
      expect(TeamRole.fromString('worshipLeader'), TeamRole.worshipLeader);
      expect(TeamRole.fromString('singer'), TeamRole.singer);
      expect(TeamRole.fromString('drummer'), TeamRole.drummer);
      expect(TeamRole.fromString('invalidRole'), isNull);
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
  });

  group('LoginScreen UI Widget Tests', () {
    testWidgets('LoginScreen renders email, password fields and sign in button',
        (WidgetTester tester) async {
      final mockRepo = MockAuthRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockRepo),
          ],
          child: const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      // Verify header and fields exist
      expect(find.text('Worship Team Portal'), findsOneWidget);
      expect(find.text('Sign In'), findsNWidgets(2)); // Card title + Button text
      expect(find.byType(TextFormField), findsNWidgets(2));

      // Quick access section should not exist
      expect(find.text('Quick Demo Accounts (Tap to fill)'), findsNothing);
    });
  });
}
