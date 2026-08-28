import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/profile/data/models/user_profile_model.dart';
import 'package:worship_management/features/profile/presentation/pages/profile_page.dart';

void main() {
  group('Profile Photo Database Sync & Avatar Provider Tests', () {
    test('UserProfileModel serializes profile_image_url for Supabase correctly', () {
      const user = UserProfile(
        id: '00000000-0000-4000-a000-000000000001',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {},
        profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
      );

      final model = UserProfileModel.fromEntity(user);
      final supabaseJson = model.toSupabaseJson();

      expect(supabaseJson['id'], equals('00000000-0000-4000-a000-000000000001'));
      expect(supabaseJson['profile_image_url'], equals('https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150'));

      final restored = UserProfileModel.fromJson(supabaseJson);
      expect(restored.profileImageUrl, equals(user.profileImageUrl));
    });

    test('getAvatarImageProvider handles HTTP URLs and base64 data URIs gracefully', () {
      final httpProvider = getAvatarImageProvider('https://images.unsplash.com/avatar.jpg');
      expect(httpProvider, isNotNull);

      // Base64 data URI format
      const base64DataUri = 'data:image/jpeg;base64,/9j/4AAQSkZJRg==';
      final base64Provider = getAvatarImageProvider(base64DataUri);
      expect(base64Provider, isNotNull);

      // Null or empty returns null
      expect(getAvatarImageProvider(null), isNull);
      expect(getAvatarImageProvider(''), isNull);
    });
  });
}
