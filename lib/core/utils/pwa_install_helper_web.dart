import 'package:web/web.dart' as web;

/// Returns `true` when running inside an installed Home Screen / standalone PWA.
bool isRunningStandalonePwa() {
  try {
    return web.window.matchMedia('(display-mode: standalone)').matches;
  } catch (_) {
    return false;
  }
}
