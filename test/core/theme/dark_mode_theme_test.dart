import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/theme/theme_mode_provider.dart';

double _relativeLuminance(Color c) {
  double linearize(double channel) {
    return channel <= 0.03928
        ? channel / 12.92
        : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();
  }

  return 0.2126 * linearize(c.r) +
      0.7152 * linearize(c.g) +
      0.0722 * linearize(c.b);
}

double _contrastRatio(Color a, Color b) {
  final l1 = _relativeLuminance(a);
  final l2 = _relativeLuminance(b);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Modern Dark Mode Theme & Contrast Tests', () {
    testWidgets('darkTheme defines Deep Slate surfaces and subtle non-white dividerTheme', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (context) {
              final dark = Theme.of(context);
              expect(dark.scaffoldBackgroundColor, equals(AppTheme.backgroundColorDark));
              expect(dark.colorScheme.surface, equals(AppTheme.cardColorDark));
              expect(dark.dividerTheme.color, equals(AppTheme.dividerDark));
              expect(dark.dividerColor, equals(AppTheme.dividerDark));
              // Ensure divider is dark-toned (luminance < 0.08), never a harsh bright white line
              expect(_relativeLuminance(dark.dividerTheme.color!), lessThan(0.08));
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    });

    test('dark mode typography and interactive accent meet WCAG AA (>= 4.5:1) on card surface', () {
      const cardBg = AppTheme.cardColorDark;
      expect(_contrastRatio(AppTheme.textLight, cardBg), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.textSlateDark, cardBg), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(AppTheme.primaryAccentDark, cardBg), greaterThanOrEqualTo(4.5));
    });

    test('ThemeModeNotifier persists and restores selected ThemeMode via SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});

      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), equals(ThemeMode.system));

      await container.read(themeModeProvider.notifier).setThemeMode(ThemeMode.dark);
      expect(container.read(themeModeProvider), equals(ThemeMode.dark));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('bansay_theme_mode'), equals('dark'));

      // Recreate container to verify hydration from persisted preference
      final restoredContainer = ProviderContainer();
      addTearDown(restoredContainer.dispose);
      restoredContainer.read(themeModeProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(restoredContainer.read(themeModeProvider), equals(ThemeMode.dark));
    });
  });
}
