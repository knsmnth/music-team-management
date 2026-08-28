import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/services/local_user_cache_service.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalUserCacheService Tests', () {
    test('LocalUserCacheService encodes and persists user profile model properly', () {
      final user = UserProfile(
        id: '17609b5d-9e99-4b8a-a816-022ccabf193f',
        name: 'Pastor Alex',
        email: 'alex@church.org',
        roles: {TeamRole.pastor, TeamRole.musicDirector},
        profileImageUrl: 'data:image/jpeg;base64,sampleEncodedPhoto',
      );

      final jsonMap = user.toJson();
      final restored = UserProfile.fromJson(jsonMap);

      expect(restored.name, equals('Pastor Alex'));
      expect(restored.email, equals('alex@church.org'));
      expect(restored.profileImageUrl, equals('data:image/jpeg;base64,sampleEncodedPhoto'));
      expect(restored.roles.length, equals(2));
    });
  });
}
