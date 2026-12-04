import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/core/theme/app_theme.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/service_calendar/domain/providers/calendar_state_provider.dart';
import 'package:worship_management/features/service_calendar/presentation/service_calendar_screen.dart';

class _TestAuthNotifier extends AuthNotifier {
  final UserProfile _user;
  _TestAuthNotifier(this._user);

  @override
  UserProfile? build() => _user;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildCalendarTestApp({
    required DateTime month,
    DateTime? selectedDate,
    ThemeMode themeMode = ThemeMode.dark,
  }) {
    final user = UserProfile(
      id: 'u_cal',
      name: 'Grace Tan',
      email: 'grace@church.org',
      roles: {TeamRole.singer},
    );
    return ProviderScope(
      key: ValueKey('${month.year}-${month.month}-${themeMode.name}'),
      overrides: [
        authProvider.overrideWith(() => _TestAuthNotifier(user)),
        eventsStreamProvider.overrideWith((ref) async => const <Event>[]),
        selectedCalendarMonthProvider.overrideWith((ref) => month),
        selectedCalendarDateProvider.overrideWith((ref) => selectedDate),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        home: const ServiceCalendarScreen(),
      ),
    );
  }

  group('ServiceCalendarScreen Sun-Sat Layout & Dark Mode Tests', () {
    testWidgets('renders weekday headers in exact SUN-MON-TUE-WED-THU-FRI-SAT order', (tester) async {
      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildCalendarTestApp(month: DateTime(2026, 11, 1)),
      );
      await tester.pumpAndSettle();

      const expectedOrder = ['SUN', 'MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT'];
      final xPositions = <double>[];
      for (final day in expectedOrder) {
        final finder = find.text(day);
        expect(finder, findsOneWidget);
        xPositions.add(tester.getCenter(finder).dx);
      }

      for (int i = 1; i < xPositions.length; i++) {
        expect(
          xPositions[i],
          greaterThan(xPositions[i - 1]),
          reason: '${expectedOrder[i]} must be to the right of ${expectedOrder[i - 1]}',
        );
      }
    });

    testWidgets('aligns day 1 under SUN for a Sunday-start month (Nov 2026) and under SAT for a Saturday-start month (Aug 2026)', (tester) async {
      tester.view.physicalSize = const Size(400, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // November 2026: Nov 1 is Sunday -> 0 leading days, day 1 sits under SUN column
      await tester.pumpWidget(
        buildCalendarTestApp(month: DateTime(2026, 11, 1)),
      );
      await tester.pumpAndSettle();

      final sunX = tester.getCenter(find.text('SUN')).dx;
      final nov1X = tester.getCenter(find.text('1').first).dx;
      expect((nov1X - sunX).abs(), lessThan(18.0));

      // August 2026: Aug 1 is Saturday -> 6 leading days, day 1 sits under SAT column
      await tester.pumpWidget(
        buildCalendarTestApp(month: DateTime(2026, 8, 1)),
      );
      await tester.pumpAndSettle();

      final satX = tester.getCenter(find.text('SAT')).dx;
      final aug1X = tester.getCenter(find.text('1').first).dx;
      expect((aug1X - satX).abs(), lessThan(18.0));
    });

    testWidgets('uses dark divider token instead of hardcoded light 0xFFE2E8F0 line in dark mode', (tester) async {
      await tester.pumpWidget(
        buildCalendarTestApp(
          month: DateTime(2026, 11, 1),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pumpAndSettle();

      final dividers = tester.widgetList<Divider>(find.byType(Divider));
      expect(dividers, isNotEmpty);
      for (final divider in dividers) {
        expect(
          divider.color,
          isNot(equals(const Color(0xFFE2E8F0))),
          reason: 'Calendar must not render a hardcoded bright light-mode divider in dark mode',
        );
      }
    });
  });
}
