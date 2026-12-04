import 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart' as impl;

/// Configures clean path-based URLs on Flutter Web so Supabase auth hash
/// fragments (e.g. `#access_token=...&type=recovery`) are not misinterpreted
/// as GoRouter route locations. No-op on non-web platforms.
void configureAppUrlStrategy() => impl.configureAppUrlStrategy();
