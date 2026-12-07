import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/config/url_strategy.dart';
import 'core/router/app_router.dart';
import 'core/services/local_user_cache_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/domain/entities/auth_callback_info.dart';
import 'features/auth/domain/providers/auth_provider.dart';
import 'features/song_library/data/datasources/local_song_data_source.dart';
import 'features/song_library/data/datasources/web_local_song_data_source.dart';
import 'features/song_library/data/repositories/song_repository_impl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureAppUrlStrategy();

  // Capture initial web auth callback params (recovery hint, token_hash, or errors)
  // before Supabase.initialize() exchanges tokens and strips URL parameters.
  final initialCallbackInfo =
      kIsWeb ? AuthCallbackInfo.fromUri(Uri.base) : const AuthCallbackInfo.none();

  // Run independent local initializers concurrently so startup never waits sequentially
  final supabaseFuture = Supabase.initialize(
    url: SupabaseConfig.url,
    publishableKey: SupabaseConfig.publishableKey,
  );
  final localSongDataSourceFuture = kIsWeb
      ? WebLocalSongDataSourceImpl.init()
      : initNativeLocalSongDataSource();
  final cachedUserFuture = LocalUserCacheService.getCachedUserProfile();

  await supabaseFuture;
  final localSongDataSource = await localSongDataSourceFuture;
  final cachedUser = await cachedUserFuture;

  final isInitialRecoverySession = initialCallbackInfo.isRecoveryHint &&
      !initialCallbackInfo.hasTokenHash &&
      Supabase.instance.client.auth.currentUser != null;

  // Seed initial dummy data locally in persistent storage if empty (no network calls)
  final container = ProviderContainer(
    overrides: [
      localSongDataSourceProvider.overrideWithValue(localSongDataSource),
      initialCachedUserProvider.overrideWithValue(cachedUser),
      initialAuthCallbackInfoProvider.overrideWithValue(initialCallbackInfo),
      initialPasswordRecoveryModeProvider.overrideWithValue(isInitialRecoverySession),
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
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: 'Bansay',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
