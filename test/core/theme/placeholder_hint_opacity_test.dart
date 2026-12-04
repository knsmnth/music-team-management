import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:worship_management/core/theme/app_theme.dart';

import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Placeholder & Hint Text Opacity Tests', () {
    testWidgets('LightTheme inputDecorationTheme has lessened hint text opacity', (tester) async {
      final theme = AppTheme.lightTheme;
      final hintStyle = theme.inputDecorationTheme.hintStyle;
      expect(hintStyle, isNotNull);
      expect(hintStyle!.color, isNotNull);
      // Verify hint color opacity is softened (< 0.6) to clearly denote placeholder guides
      expect(hintStyle.color!.a, lessThan(0.6));
    });

    testWidgets('DarkTheme inputDecorationTheme has lessened hint text opacity', (tester) async {
      final theme = AppTheme.darkTheme;
      final hintStyle = theme.inputDecorationTheme.hintStyle;
      expect(hintStyle, isNotNull);
      expect(hintStyle!.color, isNotNull);
      // Verify dark mode hint color opacity is softened (< 0.6)
      expect(hintStyle.color!.a, lessThan(0.6));
    });

    testWidgets('AppTheme.placeholderHintStyle provides softened guidance style', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: Builder(
            builder: (context) {
              final style = AppTheme.placeholderHintStyle(context);
              expect(style.color!.a, lessThan(0.6));
              return const SizedBox();
            },
          ),
        ),
      );
    });
  });
}
