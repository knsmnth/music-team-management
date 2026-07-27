import 'package:flutter/foundation.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../song_library/domain/entities/song.dart';

@immutable
class Event {
  final String id;
  final String title;
  final DateTime dateTime;
  final String location;
  
  /// Role assignments mapping roles to list of user profiles.
  /// Example: { TeamRole.bassist: [UserProfile], TeamRole.singer: [UserProfile, UserProfile] }
  final Map<TeamRole, List<UserProfile>> assignedMembers;
  
  /// The designated Worship Leader for the event.
  final UserProfile? worshipLeader;
  
  /// Fast Songs in the Song List
  final List<Song> fastSongs;
  
  /// Slow Songs in the Song List
  final List<Song> slowSongs;
  
  /// YouTube links attached to this event
  final List<String> youtubeLinks;

  /// User IDs of members who have seen this event scheduling.
  final Set<String> seenUserIds;

  /// User IDs of members who have confirmed their assignment.
  final Set<String> confirmedUserIds;

  const Event({
    required this.id,
    required this.title,
    required this.dateTime,
    required this.location,
    required this.assignedMembers,
    this.worshipLeader,
    required this.fastSongs,
    required this.slowSongs,
    required this.youtubeLinks,
    required this.seenUserIds,
    required this.confirmedUserIds,
  });

  // ==========================================
  // Permissions & Role Checks
  // ==========================================

  /// Checks if a user is authorized to create events, set date/time/location,
  /// and assign user profiles to roles.
  /// ONLY Music Directors can perform these actions.
  bool canManageEvent(UserProfile user) {
    return user.isMusicDirector;
  }

  /// Checks if a user is authorized to edit the Song List (Fast/Slow songs)
  /// and attach YouTube links.
  /// When assigned to an event, the Worship Leader is the ONLY role that can perform these actions.
  bool canEditSongsAndLinks(UserProfile user) {
    if (worshipLeader == null) return false;
    return worshipLeader!.id == user.id;
  }

  // ==========================================
  // Seen & Confirmation Receipts
  // ==========================================

  /// Checks if a specific user has seen the event.
  bool hasSeen(String userId) => seenUserIds.contains(userId);

  /// Checks if a specific user has confirmed their assignment.
  bool hasConfirmed(String userId) => confirmedUserIds.contains(userId);

  // ==========================================
  // CopyWith & Utility Methods
  // ==========================================

  Event copyWith({
    String? id,
    String? title,
    DateTime? dateTime,
    String? location,
    Map<TeamRole, List<UserProfile>>? assignedMembers,
    UserProfile? worshipLeader,
    List<Song>? fastSongs,
    List<Song>? slowSongs,
    List<String>? youtubeLinks,
    Set<String>? seenUserIds,
    Set<String>? confirmedUserIds,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      location: location ?? this.location,
      assignedMembers: assignedMembers ?? this.assignedMembers,
      worshipLeader: worshipLeader ?? this.worshipLeader,
      fastSongs: fastSongs ?? this.fastSongs,
      slowSongs: slowSongs ?? this.slowSongs,
      youtubeLinks: youtubeLinks ?? this.youtubeLinks,
      seenUserIds: seenUserIds ?? this.seenUserIds,
      confirmedUserIds: confirmedUserIds ?? this.confirmedUserIds,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Event &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          dateTime == other.dateTime &&
          location == other.location &&
          mapEquals(assignedMembers, other.assignedMembers) &&
          worshipLeader == other.worshipLeader &&
          listEquals(fastSongs, other.fastSongs) &&
          listEquals(slowSongs, other.slowSongs) &&
          listEquals(youtubeLinks, other.youtubeLinks) &&
          setEquals(seenUserIds, other.seenUserIds) &&
          setEquals(confirmedUserIds, other.confirmedUserIds);

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      dateTime.hashCode ^
      location.hashCode ^
      assignedMembers.hashCode ^
      worshipLeader.hashCode ^
      fastSongs.hashCode ^
      slowSongs.hashCode ^
      youtubeLinks.hashCode ^
      seenUserIds.hashCode ^
      confirmedUserIds.hashCode;

  @override
  String toString() {
    return 'Event(id: $id, title: $title, dateTime: $dateTime, location: $location, worshipLeader: ${worshipLeader?.name}, fastSongsCount: ${fastSongs.length}, slowSongsCount: ${slowSongs.length})';
  }
}
