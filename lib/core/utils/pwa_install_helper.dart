import 'package:flutter/foundation.dart';
import 'pwa_install_helper_stub.dart'
    if (dart.library.js_interop) 'pwa_install_helper_web.dart' as pwa_web;

/// Utilities for detecting iOS Web/Safari PWA installation eligibility.
class PwaInstallHelper {
  PwaInstallHelper._();

  static bool get isStandalone => kIsWeb && pwa_web.isRunningStandalonePwa();

  static bool get shouldSuggestIosInstall =>
      kIsWeb && defaultTargetPlatform == TargetPlatform.iOS && !isStandalone;
}
