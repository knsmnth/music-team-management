import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/database/isar_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/song_library/data/repositories/song_repository_impl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase backend
  await Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );

  // Initialize Isar database instance
  final isar = await IsarService.init();

  // Seed initial dummy data if database is empty
  final container = ProviderContainer(
    overrides: [
      isarProvider.overrideWithValue(isar),
    ],
  );
  await container.read(songRepositoryProvider).seedDummyData();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const WorshipManagementApp(),
    ),
  );
}

class WorshipManagementApp extends ConsumerWidget {
  const WorshipManagementApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(goRouterProvider);
    return MaterialApp.router(
      title: 'Worship Team Management',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
