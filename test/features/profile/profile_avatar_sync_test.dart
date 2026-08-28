import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/utils/avatar_image_helper.dart';
import 'package:worship_management/core/widgets/user_avatar_view.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/dashboard/presentation/dashboard_screen.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/profile/domain/providers/profile_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  group('Profile Avatar & Information Synchronization Tests', () {
    test('getAvatarImageProvider handles network, base64, and empty URLs safely', () {
      // 1. Empty / null
      expect(getAvatarImageProvider(null), isNull);
      expect(getAvatarImageProvider(''), isNull);
      expect(getAvatarImageProvider('   '), isNull);

      // 2. HTTPS URL
      final networkProvider = getAvatarImageProvider('https://images.unsplash.com/photo-123');
      expect(networkProvider, isA<NetworkImage>());

      // 3. Base64 Data URL
      final dummyBytes = [0, 1, 2, 3, 4];
      final base64Url = 'data:image/jpeg;base64,${base64Encode(dummyBytes)}';
      final memoryProvider = getAvatarImageProvider(base64Url);
      expect(memoryProvider, isA<MemoryImage>());
    });

    testWidgets('UserAvatarView renders initial letter fallback when avatarUrl is null', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: const Scaffold(
            body: UserAvatarView(
              avatarUrl: null,
              name: 'Pastor Alex',
              radius: 24,
            ),
          ),
        ),
      );

      expect(find.text('P'), findsOneWidget);
    });

    test('allProfilesProvider automatically incorporates active logged-in user updates', () async {
      final dummyBytes = [0xFF, 0xD8, 0xFF, 0xE0];
      final newAvatar = 'data:image/jpeg;base64,${base64Encode(dummyBytes)}';

      final container = ProviderContainer();
      final updatedUser = UserProfile(
        id: '17609b5d-9e99-4b8a-a816-022ccabf193f',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.pastor, TeamRole.musicDirector},
        profileImageUrl: newAvatar,
      );

      container.read(authProvider.notifier).updateActiveProfile(updatedUser);

      final profiles = await container.read(allProfilesProvider.future);
      final alex = profiles.firstWhere((p) => p.name == 'Pastor Alex');

      expect(alex.profileImageUrl, equals(newAvatar));
    });

    testWidgets('UserAvatarView renders updated UserProfile photo and initial letter', (tester) async {
      final user = UserProfile(
        id: '17609b5d-9e99-4b8a-a816-022ccabf193f',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.pastor, TeamRole.musicDirector},
        profileImageUrl: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: UserAvatarView(
              avatarUrl: user.profileImageUrl,
              name: user.name,
              radius: 24,
            ),
          ),
        ),
      );

      // Verify initial letter fallback 'P' for Pastor Alex
      expect(find.text('P'), findsOneWidget);
    });
  });
}
