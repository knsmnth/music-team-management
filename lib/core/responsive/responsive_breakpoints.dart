import 'package:flutter/material.dart';

/// Canonical device width classes for Bansay across phones, tablets, laptops,
/// and wide desktop monitors.
enum AppDeviceClass {
  /// Ultra-compact phones (e.g. iPhone SE 320px, small Android phones < 380dp).
  compactPhone,

  /// Standard & large phones (380dp – 599dp).
  phone,

  /// Tablets / iPads & split-screen desktop panes (600dp – 1023dp).
  tablet,

  /// Laptops & landscape iPad Pro (1024dp – 1439dp).
  laptop,

  /// Wide desktop monitors (>= 1440dp).
  desktop,
}

/// Centralized responsive breakpoint constants used consistently across shells,
/// pages, grids, split views, and adaptive modals.
class ResponsiveBreakpoints {
  ResponsiveBreakpoints._();

  static const double compactPhoneMax = 380.0;
  static const double phoneMax = 600.0;
  static const double tabletMax = 1024.0;
  static const double laptopMax = 1440.0;

  /// Viewport height threshold for phone landscape / compact height windows.
  static const double shortHeightMax = 500.0;

  /// Content-pane split thresholds (evaluated via LayoutBuilder maxWidth).
  static const double splitMedium = 840.0;
  static const double splitWide = 900.0;
  static const double editorSplit = 960.0;

  /// Standard max-width containers for readable content across large monitors.
  static const double maxFormWidth = 460.0;
  static const double maxReadingWidth = 840.0;
  static const double maxHubWidth = 1200.0;
  static const double maxCanvasWidth = 1280.0;

  /// Navigation chrome widths for tablet rail & desktop sidebar.
  static const double tabletRailWidth = 84.0;
  static const double laptopSidebarWidth = 248.0;
  static const double desktopSidebarWidth = 264.0;

  static AppDeviceClass classifyWidth(double width) {
    if (width < compactPhoneMax) return AppDeviceClass.compactPhone;
    if (width < phoneMax) return AppDeviceClass.phone;
    if (width < tabletMax) return AppDeviceClass.tablet;
    if (width < laptopMax) return AppDeviceClass.laptop;
    return AppDeviceClass.desktop;
  }

  /// Computes balanced card column counts from available content width
  /// (typically from `LayoutBuilder` constraints).
  static int columnsForWidth(
    double availableWidth, {
    double twoColMinWidth = 640.0,
    double threeColMinWidth = 1040.0,
    int maxColumns = 3,
  }) {
    if (maxColumns >= 3 && availableWidth >= threeColMinWidth) return 3;
    if (maxColumns >= 2 && availableWidth >= twoColMinWidth) return 2;
    return 1;
  }

  /// Adaptive horizontal page gutter based on available width.
  static double gutterForWidth(double width) {
    switch (classifyWidth(width)) {
      case AppDeviceClass.compactPhone:
        return 12.0;
      case AppDeviceClass.phone:
        return 16.0;
      case AppDeviceClass.tablet:
        return 24.0;
      case AppDeviceClass.laptop:
        return 28.0;
      case AppDeviceClass.desktop:
        return 32.0;
    }
  }
}

/// Immutable snapshot of responsive viewport metrics for the current [BuildContext].
class ResponsiveInfo {
  final Size size;
  final AppDeviceClass deviceClass;

  const ResponsiveInfo({
    required this.size,
    required this.deviceClass,
  });

  factory ResponsiveInfo.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return ResponsiveInfo(
      size: size,
      deviceClass: ResponsiveBreakpoints.classifyWidth(size.width),
    );
  }

  double get width => size.width;
  double get height => size.height;

  bool get isCompactPhone => deviceClass == AppDeviceClass.compactPhone;
  bool get isPhone =>
      deviceClass == AppDeviceClass.compactPhone ||
      deviceClass == AppDeviceClass.phone;
  bool get isTablet => deviceClass == AppDeviceClass.tablet;
  bool get isLaptop => deviceClass == AppDeviceClass.laptop;
  bool get isDesktop => deviceClass == AppDeviceClass.desktop;

  /// True for tablets, laptops, and desktops (>= 600dp).
  bool get isTabletOrLarger => !isPhone;

  /// True for laptops and wide desktop displays (>= 1024dp).
  bool get isDesktopOrLaptop => isLaptop || isDesktop;

  /// True when rendered in a short-height landscape viewport (e.g. phone rotated).
  bool get isShortLandscape =>
      height < ResponsiveBreakpoints.shortHeightMax && width > height;

  double get pageGutter => ResponsiveBreakpoints.gutterForWidth(width);

  EdgeInsets get pageHorizontalPadding =>
      EdgeInsets.symmetric(horizontal: pageGutter);

  double get sectionSpacing => isPhone ? 20.0 : 24.0;

  double get cardSpacing => isCompactPhone ? 10.0 : (isPhone ? 12.0 : 16.0);
}

/// Ergonomic [BuildContext] helpers for responsive queries.
extension ResponsiveBuildContextX on BuildContext {
  ResponsiveInfo get responsive => ResponsiveInfo.of(this);
  bool get isCompactPhone => responsive.isCompactPhone;
  bool get isPhone => responsive.isPhone;
  bool get isTablet => responsive.isTablet;
  bool get isTabletOrLarger => responsive.isTabletOrLarger;
  bool get isDesktopOrLaptop => responsive.isDesktopOrLaptop;
  bool get isShortLandscape => responsive.isShortLandscape;
}
