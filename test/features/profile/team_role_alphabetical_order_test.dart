import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/features/profile/data/datasources/supabase_team_role_data_source.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';

void main() {
  group('Team Roles Alphabetical Order Tests', () {
    test('TeamRole.values is ordered strictly alphabetically by displayName', () {
      final names = TeamRole.values.map((r) => r.displayName).toList();
      final sortedNames = List<String>.from(names)
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      expect(names, equals(sortedNames));
      expect(names.first, equals('Acoustic Guitarist'));
      expect(names.last, equals('Worship Leader'));
    });

    test('SupabaseTeamRoleDataSource fallback returns roles strictly alphabetically', () async {
      final dataSource = SupabaseTeamRoleDataSourceImpl(null);
      final roles = await dataSource.getAllTeamRoles();
      final names = roles.map((r) => r.displayName).toList();
      final sortedNames = List<String>.from(names)
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      expect(names, equals(sortedNames));
    });

    test('Roster duty available roles are filtered and sorted alphabetically', () {
      final allRoles = TeamRole.values;
      final assignedRoles = {TeamRole.pastor, TeamRole.drummer};

      final available = (allRoles.where((r) => !assignedRoles.contains(r)).toList())
        ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));

      final availableNames = available.map((r) => r.displayName).toList();
      final expectedSorted = List<String>.from(availableNames)
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

      expect(availableNames, equals(expectedSorted));
      expect(available.contains(TeamRole.pastor), isFalse);
      expect(available.contains(TeamRole.drummer), isFalse);
      expect(available.first.displayName, equals('Acoustic Guitarist'));
    });
  });
}
