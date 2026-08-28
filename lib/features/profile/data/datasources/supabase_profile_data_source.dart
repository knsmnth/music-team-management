import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/team_role.dart';
import '../../domain/entities/user_profile.dart';
import '../models/user_profile_model.dart';

abstract class SupabaseProfileDataSource {
  Future<List<UserProfile>> getAllProfiles();
  Future<UserProfile?> getProfileById(String id);
  Future<void> upsertProfile(UserProfile profile);
}

class SupabaseProfileDataSourceImpl implements SupabaseProfileDataSource {
  final SupabaseClient? client;

  SupabaseProfileDataSourceImpl(this.client);

  static final List<UserProfile> _fallbackProfiles = [
    UserProfile(
      id: '17609b5d-9e99-4b8a-a816-022ccabf193f',
      name: 'Pastor Alex',
      email: 'alex@church.org',
      roles: {TeamRole.pastor, TeamRole.musicDirector, TeamRole.acousticGuitarist},
      profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    ),
    UserProfile(
      id: 'e8c36471-ba47-42bc-b1f3-6a0e9f20689e',
      name: 'Sarah Smith',
      email: 'sarah@church.org',
      roles: {TeamRole.worshipLeader, TeamRole.singer, TeamRole.keyboardist},
      profileImageUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
    ),
    UserProfile(
      id: 'bf185641-5b2b-4733-9b7c-7add8b04aec4',
      name: 'David Lee',
      email: 'david@church.org',
      roles: {TeamRole.drummer},
      profileImageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
    ),
    UserProfile(
      id: '2a1c0d5e-9e99-4b8a-a816-022ccabf0001',
      name: 'Alex Morgan',
      email: 'alex.morgan@church.org',
      roles: {TeamRole.worshipLeader, TeamRole.singer},
      profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=150',
    ),
    UserProfile(
      id: '2a1c0d5e-9e99-4b8a-a816-022ccabf0002',
      name: 'Jessica Taylor',
      email: 'jessica.taylor@church.org',
      roles: {TeamRole.singer, TeamRole.backUpSingers},
      profileImageUrl: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
    ),
    UserProfile(
      id: '2a1c0d5e-9e99-4b8a-a816-022ccabf0003',
      name: 'Ryan Smith',
      email: 'ryan.smith@church.org',
      roles: {TeamRole.singer, TeamRole.backUpSingers},
      profileImageUrl: 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=150',
    ),
    UserProfile(
      id: '2a1c0d5e-9e99-4b8a-a816-022ccabf0004',
      name: 'David Chen',
      email: 'david.chen@church.org',
      roles: {TeamRole.electricGuitarist, TeamRole.leadGuitarist},
      profileImageUrl: 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=150',
    ),
    UserProfile(
      id: '2a1c0d5e-9e99-4b8a-a816-022ccabf0005',
      name: 'Michael Brown',
      email: 'michael.brown@church.org',
      roles: {TeamRole.bassist},
      profileImageUrl: 'https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=150',
    ),
  ];

  @override
  Future<List<UserProfile>> getAllProfiles() async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase.from('profiles').select().order('name', ascending: true);
      final list = response as List<dynamic>;
      final fetched = list.map((json) => UserProfileModel.fromJson(Map<String, dynamic>.from(json))).toList();
      for (final p in fetched) {
        final idx = _fallbackProfiles.indexWhere((f) => f.id == p.id);
        if (idx >= 0) {
          _fallbackProfiles[idx] = p;
        } else {
          _fallbackProfiles.add(p);
        }
      }
      return fetched;
    } catch (e, stack) {
      debugPrint('[SupabaseProfileDataSource] Error fetching profiles: $e\n$stack');
      return _fallbackProfiles;
    }
  }

  @override
  Future<UserProfile?> getProfileById(String id) async {
    try {
      final supabase = client ?? Supabase.instance.client;
      final response = await supabase.from('profiles').select().eq('id', id).maybeSingle();
      if (response == null) {
        return _fallbackProfiles.firstWhere((p) => p.id == id, orElse: () => _fallbackProfiles.first);
      }
      return UserProfileModel.fromJson(Map<String, dynamic>.from(response));
    } catch (e, stack) {
      debugPrint('[SupabaseProfileDataSource] Error fetching profile $id: $e\n$stack');
      return _fallbackProfiles.firstWhere((p) => p.id == id, orElse: () => _fallbackProfiles.first);
    }
  }

  @override
  Future<void> upsertProfile(UserProfile profile) async {
    final idx = _fallbackProfiles.indexWhere((p) =>
        p.id == profile.id ||
        (p.email.isNotEmpty && p.email.toLowerCase() == profile.email.toLowerCase()) ||
        p.name.trim().toLowerCase() == profile.name.trim().toLowerCase());
    if (idx >= 0) {
      _fallbackProfiles[idx] = profile;
    } else {
      _fallbackProfiles.add(profile);
    }

    try {
      final supabase = client ?? Supabase.instance.client;
      final model = UserProfileModel.fromEntity(profile);
      await supabase.from('profiles').upsert(
        model.toSupabaseJson(),
        onConflict: 'id',
      );
      debugPrint('[SupabaseProfileDataSource] Successfully upserted profile: ${profile.name}');
    } catch (e, stack) {
      debugPrint('[SupabaseProfileDataSource] Error upserting profile ${profile.id}: $e\n$stack');
    }
  }
}

final supabaseProfileDataSourceProvider = Provider<SupabaseProfileDataSource>((ref) {
  SupabaseClient? client;
  try {
    client = Supabase.instance.client;
  } catch (_) {
    client = null;
  }
  return SupabaseProfileDataSourceImpl(client);
});
