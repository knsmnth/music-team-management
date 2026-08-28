import '../../profile/domain/entities/user_profile.dart';
import '../../profile/domain/entities/team_role.dart';
import '../../song_library/domain/entities/song_list.dart';
import '../../service_calendar/domain/entities/event.dart';

class DummyDashboardData {
  static const currentUser = UserProfile(
    id: 'user_001',
    name: 'Alex Morgan',
    email: 'alex.morgan@worshipteam.org',
    roles: {
      TeamRole.musicDirector,
      TeamRole.worshipLeader,
      TeamRole.electricGuitarist,
    },
    profileImageUrl: 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&q=80&w=300',
  );

  static final List<SongList> recentSongLists = [
    SongList(
      id: 'list_001',
      title: 'Sunday Morning Praise',
      date: DateTime(2026, 8, 2),
      songCount: 5,
      status: 'Ready',
      coverImageUrl: 'https://images.unsplash.com/photo-1511671782779-c97d3d27a1d4?auto=format&fit=crop&q=80&w=600',
    ),
    SongList(
      id: 'list_002',
      title: 'Midweek Prayer & Worship',
      date: DateTime(2026, 8, 5),
      songCount: 4,
      status: 'Pending',
      coverImageUrl: 'https://images.unsplash.com/photo-1465847899084-d164df4dedc6?auto=format&fit=crop&q=80&w=600',
    ),
    SongList(
      id: 'list_003',
      title: 'Youth Service Set',
      date: DateTime(2026, 8, 8),
      songCount: 6,
      status: 'Ready',
      coverImageUrl: 'https://images.unsplash.com/photo-1470225620780-dba8ba36b745?auto=format&fit=crop&q=80&w=600',
    ),
  ];

  static final List<Event> upcomingServices = [
    Event(
      id: 'event_001',
      title: 'Sunday Worship Service',
      dateTime: DateTime(2026, 8, 2, 9, 0),
      location: 'Main Sanctuary • 9:00 AM',
      assignedMembers: const {
        TeamRole.worshipLeader: [currentUser],
      },
      worshipLeader: currentUser,
      fastSongs: const [],
      slowSongs: const [],
      youtubeLinks: const [],
      seenUserIds: const {'user_001'},
      confirmedUserIds: const {'user_001'},
    ),
    Event(
      id: 'event_002',
      title: 'Midweek Prayer Meeting',
      dateTime: DateTime(2026, 8, 5, 19, 0),
      location: 'Chapel Room B • 7:00 PM',
      assignedMembers: const {
        TeamRole.worshipLeader: [currentUser],
      },
      worshipLeader: currentUser,
      fastSongs: const [],
      slowSongs: const [],
      youtubeLinks: const [],
      seenUserIds: const {'user_001'},
      confirmedUserIds: const {},
    ),
    Event(
      id: 'event_003',
      title: 'Youth Night Worship',
      dateTime: DateTime(2026, 8, 8, 18, 30),
      location: 'Youth Center • 6:30 PM',
      assignedMembers: const {
        TeamRole.worshipLeader: [currentUser],
      },
      worshipLeader: currentUser,
      fastSongs: const [],
      slowSongs: const [],
      youtubeLinks: const [],
      seenUserIds: const {},
      confirmedUserIds: const {},
    ),
  ];
}
