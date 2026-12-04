import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/core/widgets/main_scaffold_with_nav_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const sampleItems = [
    CurvedNavBarItem(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
    ),
    CurvedNavBarItem(
      label: 'Songs',
      icon: Icons.music_note_outlined,
      activeIcon: Icons.music_note_rounded,
    ),
    CurvedNavBarItem(
      label: 'Calendar',
      icon: Icons.calendar_today_outlined,
      activeIcon: Icons.calendar_today_rounded,
    ),
    CurvedNavBarItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      showBadge: true,
    ),
  ];

  group('CurvedNotchedNavBar Tests', () {
    testWidgets(
      'animates smoothly between tabs, shows active label only, and renders cleanly at 360px in Light & Dark modes',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        int currentIndex = 0;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: ThemeMode.light,
                home: Scaffold(
                  body: const Center(child: Text('Body')),
                  bottomNavigationBar: CurvedNotchedNavBar(
                    selectedIndex: currentIndex,
                    items: sampleItems,
                    onItemSelected: (i) => setState(() => currentIndex = i),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        // Active label only: Dashboard visible, inactive tab text labels hidden
        expect(find.text('Dashboard'), findsOneWidget);
        expect(find.text('Songs'), findsNothing);
        expect(find.text('Calendar'), findsNothing);
        expect(find.text('Profile'), findsNothing);

        // Tap Songs tab via tooltip -> animates notch & updates active label to Songs
        await tester.tap(find.byTooltip('Songs'));
        await tester.pumpAndSettle();
        expect(currentIndex, 1);
        expect(find.text('Songs'), findsOneWidget);
        expect(find.text('Dashboard'), findsNothing);

        // Tap Profile tab -> active label switches to Profile
        await tester.tap(find.byTooltip('Profile'));
        await tester.pumpAndSettle();
        expect(currentIndex, 3);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.text('Songs'), findsNothing);
      },
    );

    testWidgets('renders cleanly in Dark Mode at 360px width without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.dark,
          home: Scaffold(
            body: const Center(child: Text('Dark Body')),
            bottomNavigationBar: CurvedNotchedNavBar(
              selectedIndex: 2,
              items: sampleItems,
              onItemSelected: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Calendar'), findsOneWidget);
      expect(find.byIcon(Icons.calendar_today_rounded), findsOneWidget);
    });
  });
}
