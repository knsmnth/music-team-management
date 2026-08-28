import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/supabase_team_role_data_source.dart';
import '../entities/team_role.dart';

final teamRolesRefreshTriggerProvider = StateProvider<int>((ref) => 0);

final allTeamRolesProvider = FutureProvider<List<TeamRole>>((ref) async {
  ref.watch(teamRolesRefreshTriggerProvider);
  final dataSource = ref.watch(supabaseTeamRoleDataSourceProvider);
  return await dataSource.getAllTeamRoles();
});
