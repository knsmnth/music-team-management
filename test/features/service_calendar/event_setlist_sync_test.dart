import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:worship_management/features/auth/domain/providers/auth_provider.dart';
import 'package:worship_management/features/profile/domain/entities/team_role.dart';
import 'package:worship_management/features/profile/domain/entities/user_profile.dart';
import 'package:worship_management/features/service_calendar/data/repositories/event_repository_impl.dart';
import 'package:worship_management/features/service_calendar/domain/entities/event.dart';
import 'package:worship_management/features/service_calendar/presentation/pages/event_detail_page.dart';
import 'package:worship_management/features/setlists/data/repositories/setlist_repository_impl.dart';
import 'package:worship_management/features/setlists/domain/entities/setlist.dart';
import 'package:worship_management/features/song_library/domain/entities/song.dart';

class MockAuthNotifier extends AuthNotifier {
  final UserProfile? user;
  MockAuthNotifier(this.user);
  @override
  UserProfile? build() => user;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('EventDetailPage Setlist & Reference Video Tests', () {
    testWidgets('EventDetailPage renders Service Setlist and Reference Audio & YouTube Videos', (tester) async {
      const eventId = '00000000-0000-4000-a000-000000000055';

      final mockUser = UserProfile(
        id: 'user_leader',
        email: 'leader@church.com',
        name: 'Worship Leader',
        roles: {TeamRole.worshipLeader},
      );

      final mockEvent = Event(
        id: eventId,
        title: 'Youth Night Service',
        dateTime: DateTime(2026, 8, 30, 18, 0),
        startTime: '18:00',
        endTime: '20:00',
        location: 'Main Sanctuary',
        status: 'Confirmed',
        assignedMembers: const {},
        confirmedUserIds: const {},
        seenUserIds: const {},
      );

      final mockSong = Song(
        id: 'song_worship_1',
        title: 'Great Are You Lord',
        artist: 'All Sons & Daughters',
        originalKey: 'G',
        content: '[G]You give life, You are love',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      final mockSetlist = Setlist(
        id: '00000000-0000-4000-a000-000000000088',
        eventId: eventId,
        eventTitle: 'Youth Night Service',
        title: 'Youth Worship Setlist',
        status: 'Ready',
        createdBy: 'Worship Leader',
        categories: [
          SetlistCategory(
            id: 'cat_worship',
            name: 'Slow Songs (Worship)',
            icon: '🕊️',
            songs: [mockSong],
          ),
        ],
        videoAttachments: [
          SetlistVideoAttachment(
            id: 'vid_01',
            url: 'https://www.youtube.com/watch?v=mock123',
            title: 'Great Are You Lord - Rehearsal Video',
            addedBy: 'Worship Leader',
            createdAt: DateTime.now(),
          ),
        ],
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith(() => MockAuthNotifier(mockUser)),
            eventByIdProvider(eventId).overrideWith((ref) => Future.value(mockEvent)),
            setlistByEventIdProvider(eventId).overrideWith((ref) => Future.value(mockSetlist)),
          ],
          child: const MaterialApp(
            home: EventDetailPage(eventId: eventId),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Setlist Title and Category
      expect(find.text('Service Setlist'), findsOneWidget);
      expect(find.text('Slow Songs (Worship)'), findsOneWidget);
      expect(find.text('Great Are You Lord'), findsOneWidget);

      // Verify Reference Audio & YouTube Videos Card
      expect(find.text('Reference Audio & YouTube Videos'), findsOneWidget);
      expect(find.text('Great Are You Lord - Rehearsal Video'), findsOneWidget);
      expect(find.text('Added by Worship Leader'), findsOneWidget);
      expect(find.text('Open Full Interactive Setlist & Chords'), findsOneWidget);
    });
  });
}
