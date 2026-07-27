import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  AppTheme._();

  // Color Constants
  static const Color primaryColor = Color(0xFF135BEC);
  static const Color backgroundColorLight = Color(0xFFF6F6F8);
  static const Color backgroundColorDark = Color(0xFF0F172A); // Slate 900
  
  static const Color textDark = Color(0xFF0F172A);
  static const Color textSlate = Color(0xFF64748B);
  static const Color textLight = Color(0xFFF8FAFC);
  
  static const Color cardColorLight = Colors.white;
  static const Color cardColorDark = Color(0xFF1E293B); // Slate 800

  // Glassmorphic Backdrop filter overlay background
  static final Color glassBackgroundColorLight = Colors.white.withOpacity(0.9);
  static final Color glassBackgroundColorDark = const Color(0xFF0F172A).withOpacity(0.8);

  /// Custom Card Shadow matching CSS: box-shadow: 0px 1px 2px rgba(0, 0, 0, 0.05)
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF000000).withOpacity(0.05),
          offset: const Offset(0, 1),
          blurRadius: 2,
          spreadRadius: 0,
        ),
      ];

  /// Standard Card Decoration
  static BoxDecoration cardDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? cardColorDark : cardColorLight,
      borderRadius: BorderRadius.circular(16),
      boxShadow: cardShadow,
      border: Border.all(
        color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        width: 1,
      ),
    );
  }

  /// Glassmorphic Blur Decoration (BackdropFilter blur effect)
  /// Use this in a stack with BackdropFilter:
  /// ```dart
  /// ClipRRect(
  ///   child: BackdropFilter(
  ///     filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
  ///     child: Container(decoration: AppTheme.glassDecoration(context)),
  ///   ),
  /// )
  /// ```
  static BoxDecoration glassDecoration(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: isDark ? glassBackgroundColorDark : glassBackgroundColorLight,
      border: Border.all(
        color: isDark ? const Color(0xFF334155).withOpacity(0.5) : const Color(0xFFE2E8F0).withOpacity(0.5),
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
      
      // Color Scheme
      colorScheme: const ColorScheme.light(
        primary: primaryColor,
        secondary: textSlate,
        surface: cardColorLight,
        background: backgroundColorLight,
        error: Color(0xFFEF4444),
        onPrimary: Colors.white,
        onSecondary: textDark,
        onSurface: textDark,
        onBackground: textDark,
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
          shape: const StadiumBorder(), // borderRadius: 9999px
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
          shape: const StadiumBorder(), // borderRadius: 9999px
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: cardColorLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
      
      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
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

  /// Dark Theme Definition
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColorDark,
      
      // Color Scheme
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: textSlate,
        surface: cardColorDark,
        background: backgroundColorDark,
        error: Color(0xFFF87171),
        onPrimary: Colors.white,
        onSecondary: textLight,
        onSurface: textLight,
        onBackground: textLight,
      ),

      // Typography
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
          shape: const StadiumBorder(), // borderRadius: 9999px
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
          shape: const StadiumBorder(), // borderRadius: 9999px
        ),
      ),

      // Card Theme
      cardTheme: CardThemeData(
        color: cardColorDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF334155), width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      ),
      
      // AppBar Theme
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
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
