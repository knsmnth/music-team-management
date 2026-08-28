import 'package:flutter/material.dart';

/// Centralized asset path constants and branding helpers for Bansay.
class AppAssets {
  AppAssets._();

  // Base directory
  static const String _imagesPath = 'assets/images';

  // Transparent emblem / logo (no box)
  static const String logoNoBox = '$_imagesPath/bansay_logo_nobox.png';

  // Full brand logo with text (no box)
  static const String logoTextNoBox = '$_imagesPath/bansay_logo_text_nobox.png';

  // Boxed icons for launcher, splash, and theme-adaptive branding
  static const String boxDarkBlue = '$_imagesPath/bansay_box_darkblue.png';
  static const String boxPurple = '$_imagesPath/bansay_box_purple.png';
  static const String boxWhite = '$_imagesPath/bansay_box_white.png';
  static const String iconPurplePadded = '$_imagesPath/bansay_icon_purple_padded.png';
  static const String iconDarkBluePadded = '$_imagesPath/bansay_icon_darkblue_padded.png';
  static const String adaptiveForeground = '$_imagesPath/bansay_adaptive_foreground.png';

  /// Returns the appropriate boxed logo based on the brightness mode:
  /// Dark Mode -> Dark Blue box logo
  /// Light Mode -> Purple box logo
  static String getThemedBoxLogo(Brightness brightness) {
    return brightness == Brightness.dark ? boxDarkBlue : boxPurple;
  }

  /// Returns the appropriate boxed logo for a given BuildContext.
  static String getThemedBoxLogoContext(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return getThemedBoxLogo(brightness);
  }
}
