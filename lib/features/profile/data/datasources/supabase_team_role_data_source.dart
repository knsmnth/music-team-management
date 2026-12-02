import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../../domain/entities/team_role.dart';

abstract class SupabaseTeamRoleDataSource {
  Future<List<TeamRole>> getAllTeamRoles();
  Future<TeamRole> addTeamRole(String displayName, {String? category});
  Future<void> deleteTeamRole(TeamRole role);
  Future<void> restoreDefaultRoles();
}

class SupabaseTeamRoleDataSourceImpl implements SupabaseTeamRoleDataSource {
  final SupabaseClient? client;
  static final Set<String> _deletedRoleNames = {};

  SupabaseTeamRoleDataSourceImpl(this.client);

  @override
  Future<List<TeamRole>> getAllTeamRoles() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase
          .from('team_roles')
          .select()
          .order('display_name', ascending: true)
          .timeout(SupabaseConfig.requestTimeout);

      final list = response as List<dynamic>;
      if (list.isEmpty) {
        final fallback = TeamRole.values.where((r) => !_deletedRoleNames.contains(r.name)).toList()
          ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
        return fallback;
      }

      final roles = list
          .map((json) => TeamRole.fromJson(Map<String, dynamic>.from(json as Map)))
          .where((r) => !_deletedRoleNames.contains(r.name))
          .toList()
        ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return roles;
    } catch (e, stack) {
      debugPrint('[SupabaseTeamRoleDataSource] Error fetching team roles: $e\n$stack');
      final fallback = TeamRole.values.where((r) => !_deletedRoleNames.contains(r.name)).toList()
        ..sort((a, b) => a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()));
      return fallback;
    }
  }

  @override
  Future<TeamRole> addTeamRole(String displayName, {String? category}) async {
    final cleanName = displayName.trim().toLowerCase().replaceAll(RegExp(r'[\s\-]+'), '_');
    final formattedDisplayName = displayName.trim();
    _deletedRoleNames.remove(cleanName);

    try {
      final supabase = client ?? Supabase.instance.client;
      final payload = {
        'name': cleanName,
        'display_name': formattedDisplayName,
        'category': category ?? 'general',
        'is_custom': true,
        'updated_at': DateTime.now().toIso8601String(),
      };

      final response = await supabase
          .from('team_roles')
          .upsert(payload, onConflict: 'name')
          .select()
          .single();

      return TeamRole.fromJson(Map<String, dynamic>.from(response));
    } catch (e, stack) {
      debugPrint('[SupabaseTeamRoleDataSource] Error adding team role "$displayName": $e\n$stack');
      return TeamRole(
        name: cleanName,
        displayName: formattedDisplayName,
        category: category ?? 'general',
        isCustom: true,
      );
    }
  }

  @override
  Future<void> deleteTeamRole(TeamRole role) async {
    _deletedRoleNames.add(role.name);
    try {
      final supabase = client ?? Supabase.instance.client;
      if (role.id.isNotEmpty) {
        await supabase.from('team_roles').delete().eq('id', role.id);
      } else {
        await supabase.from('team_roles').delete().eq('name', role.name);
      }
    } catch (e, stack) {
      debugPrint('[SupabaseTeamRoleDataSource] Error deleting team role "${role.displayName}": $e\n$stack');
    }
  }

  @override
  Future<void> restoreDefaultRoles() async {
    _deletedRoleNames.clear();
    try {
      final supabase = client ?? Supabase.instance.client;
      final defaultPayloads = TeamRole.values.map((r) => {
        'name': r.name,
        'display_name': r.displayName,
        'category': r.category,
        'is_custom': false,
        'updated_at': DateTime.now().toIso8601String(),
      }).toList();

      await supabase.from('team_roles').upsert(defaultPayloads, onConflict: 'name');
    } catch (e) {
      debugPrint('[SupabaseTeamRoleDataSource] Error restoring default roles: $e');
    }
  }
}

final supabaseTeamRoleDataSourceProvider = Provider<SupabaseTeamRoleDataSource>((ref) {
  try {
    return SupabaseTeamRoleDataSourceImpl(Supabase.instance.client);
  } catch (_) {
    return SupabaseTeamRoleDataSourceImpl(null);
  }
});
