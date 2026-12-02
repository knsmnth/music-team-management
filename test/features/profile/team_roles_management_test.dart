import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_profile_data_source.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_team_role_data_source.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';

void main() {
  group('Team Roles Management & Custom Roles Tests', () {
    test('Standard roles match predefined constants and equality checks', () {
      expect(TeamRole.pastor.displayName, equals('Pastor'));
      expect(TeamRole.musicDirector.displayName, equals('Music Director'));
      expect(TeamRole.pastor, equals(TeamRole.fromString('pastor')));
      expect(TeamRole.musicDirector, equals(TeamRole.fromString('Music Director')));
      expect(TeamRole.values.length, greaterThanOrEqualTo(16));
    });

    test('Custom role creation and JSON serialization/deserialization', () {
      final customRole = TeamRole(
        id: '12345678-1234-4234-8234-123456789012',
        name: 'violinist',
        displayName: 'Violinist',
        isCustom: true,
      );

      final json = customRole.toJson();
      expect(json['name'], equals('violinist'));
      expect(json['display_name'], equals('Violinist'));
      expect(json['is_custom'], isTrue);

      final reconstructed = TeamRole.fromJson(json);
      expect(reconstructed.name, equals('violinist'));
      expect(reconstructed.displayName, equals('Violinist'));
      expect(reconstructed.isCustom, isTrue);
      expect(reconstructed, equals(customRole));
    });

    test('TeamRole.fromString handles dynamic custom roles gracefully', () {
      final custom = TeamRole.fromString('Sound Engineer');
      expect(custom, isNotNull);
      expect(custom!.name, equals('sound_engineer'));
      expect(custom.displayName, equals('Sound Engineer'));
      expect(custom.isCustom, isTrue);
    });

    test('UserProfile seamlessly saves and parses custom and standard roles', () {
      final customRole = TeamRole.fromString('Percussionist')!;
      final user = UserProfile(
        id: 'user_123',
        name: 'Alex Morgan',
        email: 'alex@church.org',
        roles: {TeamRole.worshipLeader, customRole},
      );

      final json = user.toJson();
      expect(json['roles'], contains('worship_leader'));
      expect(json['roles'], contains('percussionist'));

      final parsed = UserProfile.fromJson(json);
      expect(parsed.roles.length, equals(2));
      expect(parsed.roles.contains(TeamRole.worshipLeader), isTrue);
      expect(parsed.roles.any((r) => r.name == 'percussionist'), isTrue);
    });

    test('SupabaseTeamRoleDataSource supports deleting and restoring roles', () async {
      final dataSource = SupabaseTeamRoleDataSourceImpl(null);

      // Initially loads roles
      final initialRoles = await dataSource.getAllTeamRoles();
      expect(initialRoles.isNotEmpty, isTrue);

      // Delete a role
      final roleToDelete = initialRoles.first;
      await dataSource.deleteTeamRole(roleToDelete);

      final rolesAfterDeletion = await dataSource.getAllTeamRoles();
      expect(rolesAfterDeletion.any((r) => r.name == roleToDelete.name), isFalse);

      // Restore defaults
      await dataSource.restoreDefaultRoles();
      final rolesAfterRestore = await dataSource.getAllTeamRoles();
      expect(rolesAfterRestore.any((r) => r.name == roleToDelete.name), isTrue);
    });

    test('SupabaseProfileDataSource properly persists assigned duties for new accounts', () async {
      final dataSource = SupabaseProfileDataSourceImpl(null);

      // 1. Create a new unassigned member
      const newMember = UserProfile(
        id: 'new_user_uuid_123',
        name: 'New Registered User',
        email: 'newuser@church.org',
        roles: {},
      );

      await dataSource.upsertProfile(newMember);

      final initialProfiles = await dataSource.getAllProfiles();
      final initialUser = initialProfiles.firstWhere((p) => p.id == 'new_user_uuid_123');
      expect(initialUser.roles, isEmpty);

      // 2. Assign duties: Singer and Media Operator
      final updatedMember = newMember.copyWith(
        roles: {TeamRole.singer, TeamRole.mediaOperator},
      );

      await dataSource.upsertProfile(updatedMember);

      final updatedProfiles = await dataSource.getAllProfiles();
      final savedUser = updatedProfiles.firstWhere((p) => p.id == 'new_user_uuid_123');
      expect(savedUser.roles.length, equals(2));
      expect(savedUser.roles.contains(TeamRole.singer), isTrue);
      expect(savedUser.roles.contains(TeamRole.mediaOperator), isTrue);
    });
  });
}
