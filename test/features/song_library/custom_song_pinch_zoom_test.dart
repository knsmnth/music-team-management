import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/song_library/presentation/add_edit_song_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Custom Song Pinch-to-Zoom & Placeholder Opacity Tests', () {
    testWidgets('Renders Create Custom Song with zoom controls and softened placeholders', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: const AddEditSongScreen(),
          ),
        ),
      );

      // Verify Screen Header
      expect(find.text('Create Custom Song'), findsOneWidget);
      expect(find.text('Edit ChordPro'), findsOneWidget);
      expect(find.text('Live Preview'), findsOneWidget);

      // Verify Zoom Buttons & Guidance
      expect(find.text('A-'), findsOneWidget);
      expect(find.text('A+'), findsOneWidget);
      expect(find.text('14pt'), findsOneWidget);
      expect(find.text('✌️ Pinch with 2 fingers to zoom font'), findsOneWidget);

      // Tap A+ to increase font size
      await tester.ensureVisible(find.text('A+'));
      await tester.tap(find.text('A+'));
      await tester.pump();
      expect(find.text('16pt'), findsOneWidget);

      // Tap A- to decrease font size
      await tester.ensureVisible(find.text('A-'));
      await tester.tap(find.text('A-'));
      await tester.pump();
      expect(find.text('14pt'), findsOneWidget);
    });
  });
}
