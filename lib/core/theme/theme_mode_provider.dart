import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _kThemeModePrefsKey = 'bansay_theme_mode';

/// Manages the application's [ThemeMode] (System, Light, or Dark) with
/// persistent local storage via [SharedPreferences].
class ThemeModeNotifier extends Notifier<ThemeMode> {
  bool _hasExplicitUpdate = false;

  @override
  ThemeMode build() {
    _loadSavedThemeMode();
    return ThemeMode.system;
  }

  Future<void> _loadSavedThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kThemeModePrefsKey);
      if (_hasExplicitUpdate || saved == null) return;
      final parsed = parseThemeMode(saved);
      if (state != parsed) {
        state = parsed;
      }
    } catch (_) {
      // Keep default ThemeMode.system if SharedPreferences is unavailable.
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _hasExplicitUpdate = true;
    state = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModePrefsKey, serializeThemeMode(mode));
    } catch (_) {
      // Ignore storage errors while still applying in-memory preference.
    }
  }

  static ThemeMode parseThemeMode(String? raw) {
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
