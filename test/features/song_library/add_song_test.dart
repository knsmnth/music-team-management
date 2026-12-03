import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/song_library/domain/services/chord_transposer.dart';
import 'package:worship_management/features/song_library/presentation/widgets/quick_chord_toolbar.dart';
import 'package:worship_management/features/song_library/presentation/widgets/chord_pro_view.dart';
import 'package:worship_management/features/song_library/presentation/add_edit_song_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('Manual Song Creation & QuickChordToolbar Tests', () {
    test('ChordTransposer computes accurate diatonic chords for any key', () {
      const keyG = 'G';
      final cI = ChordTransposer.transposeKey(keyG, 0); // G
      final cIV = ChordTransposer.transposeChord(cI, 5); // C
      final cV = ChordTransposer.transposeChord(cI, 7); // D
      final cVI = '${ChordTransposer.transposeChord(cI, 9)}m'; // Em

      expect(cI, equals('G'));
      expect(cIV, equals('C'));
      expect(cV, equals('D'));
      expect(cVI, equals('Em'));

      const keyE = 'E';
      final eI = ChordTransposer.transposeKey(keyE, 0); // E
      final eIV = ChordTransposer.transposeChord(eI, 5); // A
      final eV = ChordTransposer.transposeChord(eI, 7); // B
      final eVI = '${ChordTransposer.transposeChord(eI, 9)}m'; // C#m

      expect(eI, equals('E'));
      expect(eIV, equals('A'));
      expect(eV, equals('B'));
      expect(eVI, equals('C#m'));
    });

    testWidgets('QuickChordToolbar renders diatonic chord chips, + Add, and Delete mode', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      String? insertedToken;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickChordToolbar(
              selectedKey: 'G',
              onInsertToken: (token) {
                insertedToken = token;
              },
            ),
          ),
        ),
      );

      // Verify diatonic chords for G and "+ Add" button
      expect(find.text('G'), findsOneWidget);
      expect(find.text('C'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('Em'), findsOneWidget);
      expect(find.text('+ Verse'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);

      // Tap on chord chip 'G'
      await tester.tap(find.text('G'));
      await tester.pumpAndSettle();

      expect(insertedToken, equals('[G]'));

      // Test adding a custom chord with '+ Add'
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(find.text('Add Chord to Bar'), findsOneWidget);

      // Type custom chord 'Dsus4'
      await tester.enterText(find.byType(TextField), 'Dsus4');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add to Bar'));
      await tester.pumpAndSettle();

      // Verify 'Dsus4' is now added to the bar lineup and was inserted
      expect(find.text('Dsus4'), findsOneWidget);
      expect(insertedToken, equals('[Dsus4]'));

      // Test Delete Mode toggle
      final deleteToggleIcon = find.byIcon(Icons.delete_outline_rounded);
      expect(deleteToggleIcon, findsOneWidget);

      await tester.tap(deleteToggleIcon);
      await tester.pumpAndSettle();

      // Done label appears in delete mode
      expect(find.text('Done'), findsOneWidget);

      // Remove 'Dsus4'
      await tester.tap(find.text('Dsus4'));
      await tester.pumpAndSettle();

      // Verify 'Dsus4' was removed from the bar lineup
      expect(find.text('Dsus4'), findsNothing);

      // Exit delete mode
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Done'), findsNothing);
    });

    testWidgets('ChordProView renders manually inserted chords and section tags', (tester) async {
      const customContent = '''[Verse 1]
[G]Amazing [D]grace how [Em]sweet the [C]sound
That [G]saved a [D]wretch like [G]me

[Chorus]
[C]My chains are [G]gone, I've been set [D]free''';

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChordProView(
              content: customContent,
              originalKey: 'G',
              transposeOffset: 0,
            ),
          ),
        ),
      );

      expect(find.text('VERSE 1'), findsOneWidget);
      expect(find.text('CHORUS'), findsOneWidget);
      expect(find.text('G'), findsWidgets);
      expect(find.text('D'), findsWidgets);
      expect(find.text('Em'), findsOneWidget);
      expect(find.text('C'), findsWidgets);
    });

    testWidgets('AddEditSongScreen renders all form inputs and tabs', (tester) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddEditSongScreen(),
          ),
        ),
      );

      expect(find.text('Create Custom Song'), findsOneWidget);
      expect(find.text('Song Title *'), findsOneWidget);
      expect(find.text('Artist / Author *'), findsOneWidget);
      expect(find.text('Key'), findsOneWidget);
      expect(find.text('Genre'), findsOneWidget);
      expect(find.text('Edit ChordPro'), findsOneWidget);
      expect(find.text('Live Preview'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('Live Preview updates immediately with new lyrics and chords upon tab switch', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddEditSongScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Enter Title, Artist, and custom ChordPro content
      final formFields = find.byType(TextFormField);
      await tester.enterText(formFields.at(0), 'Walay Rason');
      await tester.pumpAndSettle();

      await tester.enterText(formFields.at(1), 'Victory Band');
      await tester.pumpAndSettle();

      // Enter custom ChordPro lyrics with specific chords
      const customLyrics = '''[Verse 1]
[G]O Dios ama[C]han tag-iya sa tanan
Ikaw ang nagmugna ning kalibutan''';

      await tester.enterText(formFields.last, customLyrics);
      await tester.pumpAndSettle();

      // Switch to Live Preview tab
      await tester.tap(find.text('Live Preview'));
      await tester.pumpAndSettle();

      // Verify that Live Preview immediately displays the updated Title, Artist, and stacked chords
      expect(find.text('Walay Rason'), findsWidgets);
      expect(find.text('Victory Band'), findsWidgets);
      expect(find.text('VERSE 1'), findsOneWidget);
      expect(find.text('G'), findsWidgets);
      expect(find.text('C'), findsWidgets);
    });

    testWidgets('ChordProView keeps lyrics on same line when chord is inserted mid-line', (tester) async {
      const line = '[C]Your love is amazing, [G]steady and strong';

      // Width 520px in Ahem test font (14px/char):
      // Whole segment "[G]steady and strong" (17 chars = 238px) wouldn't fit
      // after "[C]Your love is amazing, " (22 chars = 308px -> 546px > 520px),
      // yet "steady " alone (7 chars = 98px -> 406px <= 520px) stays on row 1.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 520,
              child: ChordProView(
                content: line,
                originalKey: 'C',
                fontSize: 14,
              ),
            ),
          ),
        ),
      );

      final yourTopLeft = tester.getTopLeft(find.text('Your '));
      final amazingTopLeft = tester.getTopLeft(find.text('amazing, '));
      final steadyTopLeft = tester.getTopLeft(find.text('steady '));
      final gChordTopLeft = tester.getTopLeft(find.text('G'));

      // "Your ", "amazing, ", and "steady " must stay on the same lyric row
      expect((steadyTopLeft.dy - yourTopLeft.dy).abs(), lessThan(2.0));
      expect((steadyTopLeft.dy - amazingTopLeft.dy).abs(), lessThan(2.0));
      // Chord "G" sits directly above "steady "
      expect(gChordTopLeft.dy, lessThan(steadyTopLeft.dy));
      expect((gChordTopLeft.dx - steadyTopLeft.dx).abs(), lessThan(4.0));
    });

    testWidgets('ChordProView keeps mid-word chord clusters unbroken and skips fake chords on plain lyrics', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 140,
              child: ChordProView(
                content: 'O Dios ama[C]han',
                originalKey: 'C',
                fontSize: 14,
              ),
            ),
          ),
        ),
      );

      final amaTopLeft = tester.getTopLeft(find.text('ama'));
      final hanTopLeft = tester.getTopLeft(find.text('han'));
      expect((amaTopLeft.dy - hanTopLeft.dy).abs(), lessThan(2.0));

      // Plain lyrics without chords render without inventing chords
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ChordProView(
              content: 'Just plain worship lyrics\nWith no chords yet',
              originalKey: 'C',
            ),
          ),
        ),
      );

      expect(find.textContaining('Just plain worship lyrics'), findsOneWidget);
      expect(find.text('C'), findsNothing);
      expect(find.text('G'), findsNothing);
    });

    testWidgets('AddEditSongScreen starts blank, has Paste button, and auto-converts pasted chords-over-lyrics', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddEditSongScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Blank lyrics box on new song & Paste button visible
      expect(find.text('Paste'), findsOneWidget);
      final formFields = find.byType(TextFormField);
      final lyricsField = tester.widget<TextFormField>(formFields.last);
      expect(lyricsField.controller!.text, isEmpty);

      // Simulate pasting a chords-over-lyrics chart
      const pastedChart = '''Verse 1:
G                 D
Amazing grace how sweet the sound''';

      await tester.enterText(formFields.last, pastedChart);
      await tester.pumpAndSettle();

      // Verify editor auto-converted to ChordPro syntax
      expect(lyricsField.controller!.text, contains('[Verse 1]'));
      expect(lyricsField.controller!.text, contains('[G]Amazing'));
      expect(lyricsField.controller!.text, contains('[D]'));

      // Switch to Live Preview and verify rendered chords & section header
      await tester.tap(find.text('Live Preview'));
      await tester.pumpAndSettle();

      expect(find.text('VERSE 1'), findsOneWidget);
      expect(find.text('G'), findsWidgets);
      expect(find.text('D'), findsWidgets);
    });

    testWidgets('Inserting chord mid-line via QuickChordToolbar keeps lyrics on same row in Live Preview', (tester) async {
      await tester.binding.setSurfaceSize(const Size(600, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: AddEditSongScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final formFields = find.byType(TextFormField);
      final lyricsController = tester.widget<TextFormField>(formFields.last).controller!;

      // Type plain lyrics and place cursor before "grace"
      await tester.enterText(formFields.last, 'Amazing grace how sweet');
      lyricsController.selection = const TextSelection.collapsed(offset: 8);
      await tester.pumpAndSettle();

      // Tap 'G' from QuickChordToolbar
      await tester.tap(find.text('G').last);
      await tester.pumpAndSettle();

      expect(lyricsController.text, equals('Amazing [G]grace how sweet'));

      // Switch to Live Preview and check 'Amazing ' and 'grace how sweet' are on the same line
      await tester.tap(find.text('Live Preview'));
      await tester.pumpAndSettle();

      final amazingPos = tester.getTopLeft(find.text('Amazing '));
      final gracePos = tester.getTopLeft(find.text('grace how sweet'));
      final gChordPos = tester.getTopLeft(find.text('G'));

      expect((gracePos.dy - amazingPos.dy).abs(), lessThan(2.0));
      expect(gChordPos.dy, lessThan(gracePos.dy));
      expect((gChordPos.dx - gracePos.dx).abs(), lessThan(4.0));
    });
  });
}
