import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../data/datasources/supabase_profile_data_source.dart';
import '../entities/user_profile.dart';

final profilesRefreshTriggerProvider = StateProvider<int>((ref) => 0);

final allProfilesProvider = FutureProvider<List<UserProfile>>((ref) async {
  ref.watch(profilesRefreshTriggerProvider);
  final currentUser = ref.watch(authProvider);
  final dataSource = ref.watch(supabaseProfileDataSourceProvider);
  final profiles = await dataSource.getAllProfiles();

  if (currentUser != null) {
    final list = List<UserProfile>.from(profiles);
    final idx = list.indexWhere((p) =>
        p.id == currentUser.id ||
        (p.email.isNotEmpty && p.email.toLowerCase() == currentUser.email.toLowerCase()) ||
        p.name.trim().toLowerCase() == currentUser.name.trim().toLowerCase());
    if (idx >= 0) {
      list[idx] = currentUser;
    } else {
      list.insert(0, currentUser);
    }
    return list;
  }
  return profiles;
});
