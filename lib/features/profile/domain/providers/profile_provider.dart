import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/supabase_profile_data_source.dart';
import '../entities/user_profile.dart';

final allProfilesProvider = FutureProvider<List<UserProfile>>((ref) async {
  final dataSource = ref.watch(supabaseProfileDataSourceProvider);
  return await dataSource.getAllProfiles();
});
