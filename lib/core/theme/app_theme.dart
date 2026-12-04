import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // Brand & Primary Accents
  static const Color primaryColor = Color(0xFF135BEC);
  static const Color primaryAccentDark = Color(0xFF60A5FA); // Sky/Cobalt 400 (>7:1 contrast on dark cards)

  // Surface Hierarchy — Light
  static const Color backgroundColorLight = Color(0xFFF6F7FB);
  static const Color cardColorLight = Colors.white;
  static const Color elevatedSurfaceLight = Color(0xFFF1F5F9);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color dividerLight = Color(0xFFE5EAF2);

  // Surface Hierarchy — Modern Deep Slate Dark (no harsh bright borders)
  static const Color backgroundColorDark = Color(0xFF0B1120); // Deep Slate canvas
  static const Color cardColorDark = Color(0xFF141C2F); // Primary card surface
  static const Color elevatedSurfaceDark = Color(0xFF1C2740); // Elevated controls/inputs/sheets
  static const Color borderDark = Color(0xFF23304A); // Soft hairline border
  static const Color dividerDark = Color(0xFF1E2A42); // Subtle dark divider (zero white lines)

  // Typography Colors
  static const Color textDark = Color(0xFF0F172A);
  static const Color textSlate = Color(0xFF64748B);
  static const Color textLight = Color(0xFFF1F5F9);
  static const Color textSlateDark = Color(0xFF94A3B8); // WCAG AA+ secondary text on dark surfaces
  static const Color textMutedDark = Color(0xFFCBD5E1); // High-legibility body copy on dark surfaces

  // Semantic Status Colors (adaptive pair helpers below)
  static const Color successLight = Color(0xFF15803D);
  static const Color successDark = Color(0xFF4ADE80);
  static const Color warningLight = Color(0xFFB45309);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color dangerLight = Color(0xFFDC2626);
  static const Color dangerDark = Color(0xFFF87171);

  // Glassmorphic Backdrop filter overlay background
  static final Color glassBackgroundColorLight = Colors.white.withValues(alpha: 0.92);
  static final Color glassBackgroundColorDark = const Color(0xFF0B1120).withValues(alpha: 0.88);

  // ===========================================================================
  // Context-Aware Semantic Color Helpers
  // ===========================================================================

  static bool isDarkMode(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffoldColor(BuildContext context) =>
      isDarkMode(context) ? backgroundColorDark : backgroundColorLight;

  static Color surfaceColor(BuildContext context) =>
      isDarkMode(context) ? cardColorDark : cardColorLight;

  static Color elevatedSurfaceColor(BuildContext context) =>
      isDarkMode(context) ? elevatedSurfaceDark : elevatedSurfaceLight;

  static Color borderColor(BuildContext context) =>
      isDarkMode(context) ? borderDark : borderLight;

  static Color dividerColor(BuildContext context) =>
      isDarkMode(context) ? dividerDark : dividerLight;

  static Color primaryTextColor(BuildContext context) =>
      isDarkMode(context) ? textLight : textDark;

  static Color secondaryTextColor(BuildContext context) =>
      isDarkMode(context) ? textSlateDark : textSlate;

  static Color bodySecondaryTextColor(BuildContext context) =>
      isDarkMode(context) ? textMutedDark : const Color(0xFF475569);

  /// Readable interactive accent color for text, links, and icons.
  /// Solid filled buttons should continue using [primaryColor] with white text.
  static Color accentColor(BuildContext context) =>
      isDarkMode(context) ? primaryAccentDark : primaryColor;

  static Color successColor(BuildContext context) =>
      isDarkMode(context) ? successDark : successLight;

  static Color warningColor(BuildContext context) =>
      isDarkMode(context) ? warningDark : warningLight;

  static Color dangerColor(BuildContext context) =>
      isDarkMode(context) ? dangerDark : dangerLight;

  /// Low opacity placeholder / hint text style for text boxes (< 0.6 alpha)
  static TextStyle placeholderHintStyle(
    BuildContext context, {
    double fontSize = 14,
    String? fontFamily,
  }) {
    final isDark = isDarkMode(context);
    final baseColor = isDark
        ? const Color(0xFFCBD5E1).withValues(alpha: 0.46)
        : const Color(0xFF64748B).withValues(alpha: 0.48);

    if (fontFamily != null) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        fontWeight: FontWeight.normal,
        color: baseColor,
      );
    }

    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: FontWeight.normal,
      color: baseColor,
    );
  }

  /// Subtle Card Shadow (light mode only; dark mode relies on clean surface elevation)
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.04),
          offset: const Offset(0, 1),
          blurRadius: 3,
          spreadRadius: 0,
        ),
      ];

  static List<BoxShadow> adaptiveCardShadow(BuildContext context) =>
      isDarkMode(context) ? const [] : cardShadow;

  /// Standard Card Decoration
  static BoxDecoration cardDecoration(
    BuildContext context, {
    double borderRadius = 16,
    Color? borderOverride,
  }) {
    final isDark = isDarkMode(context);
    return BoxDecoration(
      color: isDark ? cardColorDark : cardColorLight,
      borderRadius: BorderRadius.circular(borderRadius),
      boxShadow: isDark ? const [] : cardShadow,
      border: Border.all(
        color: borderOverride ?? (isDark ? borderDark : borderLight),
        width: 1,
      ),
    );
  }

  /// Glassmorphic Blur Decoration (BackdropFilter blur effect)
  static BoxDecoration glassDecoration(BuildContext context) {
    final isDark = isDarkMode(context);
    return BoxDecoration(
      color: isDark ? glassBackgroundColorDark : glassBackgroundColorLight,
      border: Border.all(
        color: isDark ? borderDark.withValues(alpha: 0.7) : borderLight.withValues(alpha: 0.7),
        width: 1,
      ),
    );
  }

  /// Light Theme Definition
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorLight,
      dividerColor: dividerLight,

      // Color Scheme
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: textSlate,
        surface: cardColorLight,
        surfaceContainerHighest: elevatedSurfaceLight,
        outline: borderLight,
        outlineVariant: dividerLight,
        error: Color(0xFFEF4444),
        onPrimary: Colors.white,
        onSecondary: textDark,
        onSurface: textDark,
        onSurfaceVariant: textSlate,
      ),

      // Global Divider Theme
      dividerTheme: const DividerThemeData(
        color: dividerLight,
        thickness: 1,
        space: 1,
      ),

      // Global Input & Placeholder Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF64748B).withValues(alpha: 0.48),
          fontWeight: FontWeight.normal,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.plusJakartaSans(
          color: textDark,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        floatingLabelStyle: GoogleFonts.plusJakartaSans(
          color: primaryColor,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        helperStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFF64748B).withValues(alpha: 0.75),
          fontSize: 11,
        ),
        prefixIconColor: const Color(0xFF64748B).withValues(alpha: 0.8),
        suffixIconColor: const Color(0xFF64748B).withValues(alpha: 0.8),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
      ),

      // Typography
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        const TextTheme(
          displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: textDark),
          displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textDark),
          displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textDark),
          headlineLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textDark),
          headlineMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textDark),
          headlineSmall: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textDark),
          titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textDark),
          titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textDark),
          titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textDark),
          bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, color: textDark),
          bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, color: textSlate),
          bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: textSlate),
        ),
      ),

      // Button Themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryColor,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: cardColorLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: cardColorLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardColorLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: textDark,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: textDark),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textDark,
        ),
      ),
    );
  }

  /// Dark Theme Definition — Modern Deep Slate with high contrast and subtle hairline borders
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorDark,
      dividerColor: dividerDark,

      // Color Scheme
      colorScheme: const ColorScheme.dark(
        primary: primaryAccentDark,
        secondary: textSlateDark,
        surface: cardColorDark,
        surfaceContainerHighest: elevatedSurfaceDark,
        outline: borderDark,
        outlineVariant: dividerDark,
        error: dangerDark,
        onPrimary: Color(0xFF081226),
        onSecondary: textLight,
        onSurface: textLight,
        onSurfaceVariant: textSlateDark,
      ),

      // Global Divider Theme — eliminates harsh bright Material default lines
      dividerTheme: const DividerThemeData(
        color: dividerDark,
        thickness: 1,
        space: 1,
      ),

      // Global Input & Placeholder Decoration Theme
      inputDecorationTheme: InputDecorationTheme(
        hintStyle: GoogleFonts.plusJakartaSans(
          color: const Color(0xFFCBD5E1).withValues(alpha: 0.46),
          fontWeight: FontWeight.normal,
          fontSize: 14,
        ),
        labelStyle: GoogleFonts.plusJakartaSans(
          color: textMutedDark,
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        floatingLabelStyle: GoogleFonts.plusJakartaSans(
          color: primaryAccentDark,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        helperStyle: GoogleFonts.plusJakartaSans(
          color: textSlateDark,
          fontSize: 11,
        ),
        prefixIconColor: textSlateDark,
        suffixIconColor: textSlateDark,
        filled: true,
        fillColor: elevatedSurfaceDark,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderDark),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: borderDark),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryAccentDark, width: 1.5),
        ),
      ),

      // Typography — WCAG AA+ contrast across headings and secondary text
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        const TextTheme(
          displayLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: textLight),
          displayMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: textLight),
          displaySmall: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textLight),
          headlineLarge: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: textLight),
          headlineMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: textLight),
          headlineSmall: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textLight),
          titleLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: textLight),
          titleMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: textLight),
          titleSmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textLight),
          bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, color: textLight),
          bodyMedium: TextStyle(fontSize: 14, fontWeight: FontWeight.normal, color: textSlateDark),
          bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: textSlateDark),
        ),
      ),

      // Button Themes
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryAccentDark,
          side: const BorderSide(color: borderDark, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
          shape: const StadiumBorder(),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryAccentDark,
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: cardColorDark,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderDark, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: cardColorDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderDark, width: 1),
        ),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardColorDark,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),

      listTileTheme: const ListTileThemeData(
        iconColor: textSlateDark,
        textColor: textLight,
      ),

      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryColor;
          return Colors.transparent;
        }),
        side: const BorderSide(color: textSlateDark, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      ),

      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return textSlateDark;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primaryColor;
          return elevatedSurfaceDark;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return borderDark;
        }),
      ),

      snackBarTheme: SnackBarThemeData(
        backgroundColor: elevatedSurfaceDark,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: textLight,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: borderDark),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: backgroundColorDark,
        surfaceTintColor: Colors.transparent,
        indicatorColor: primaryAccentDark.withValues(alpha: 0.16),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? primaryAccentDark : textSlateDark,
          );
        }),
      ),

      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: const IconThemeData(color: textLight),
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textLight,
        ),
      ),
    );
  }
}
