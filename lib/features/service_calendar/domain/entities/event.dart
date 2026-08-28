import 'package:flutter/foundation.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../song_library/domain/entities/song.dart';

@immutable
class Event {
  final String id;
  final String title;
  final DateTime dateTime;
  final String startTime;
  final String endTime;
  final String location;
  final String status;
  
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

  /// User IDs of members who have declined / marked unavailable for their assignment.
  final Set<String> declinedUserIds;

  const Event({
    required this.id,
    required this.title,
    required this.dateTime,
    this.startTime = '9:00 AM',
    this.endTime = '11:30 AM',
    required this.location,
    this.status = 'Scheduled',
    required this.assignedMembers,
    this.worshipLeader,
    this.fastSongs = const [],
    this.slowSongs = const [],
    this.youtubeLinks = const [],
    this.seenUserIds = const {},
    this.confirmedUserIds = const {},
    this.declinedUserIds = const {},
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

  /// Checks if a specific user ID or name has confirmed their assignment.
  bool hasConfirmed(String idOrName) => confirmedUserIds.contains(idOrName);

  /// Checks if a specific user ID or name has declined / marked unavailable.
  bool hasDeclined(String idOrName) => declinedUserIds.contains(idOrName);

  /// Checks if a member entity has confirmed by either ID or name.
  bool isMemberConfirmed(UserProfile member) =>
      confirmedUserIds.contains(member.id) || confirmedUserIds.contains(member.name);

  /// Checks if a member entity has declined by either ID or name.
  bool isMemberDeclined(UserProfile member) =>
      declinedUserIds.contains(member.id) || declinedUserIds.contains(member.name);

  /// Dynamic check whether the service is confirmed.
  /// Returns true ONLY if all assigned team role members have confirmed their assignment and none have declined.
  bool get isConfirmed {
    if (assignedMembers.isEmpty) return false;
    final allAssigned = assignedMembers.values.expand((list) => list).toList();
    if (allAssigned.isEmpty) return false;

    // Check that every assigned member has confirmed
    final allConfirmed = allAssigned.every((u) => isMemberConfirmed(u));
    if (!allConfirmed) return false;

    // Ensure no member has declined
    final anyDeclined = allAssigned.any((u) => isMemberDeclined(u));
    if (anyDeclined) return false;

    return true;
  }

  /// Returns the effective display status:
  /// - 'Confirmed' if all assigned members are confirmed.
  /// - 'Action Required' if any assigned member has declined.
  /// - 'Pending' or 'Scheduled' when role confirmations are pending.
  String get effectiveStatus {
    if (isConfirmed) return 'Confirmed';

    final allAssigned = assignedMembers.values.expand((list) => list).toList();
    if (allAssigned.isNotEmpty) {
      final anyDeclined = allAssigned.any((u) => isMemberDeclined(u));
      if (anyDeclined) return 'Action Required';

      final confirmedCount = allAssigned.where((u) => isMemberConfirmed(u)).length;
      if (confirmedCount > 0) {
        return 'Pending ($confirmedCount/${allAssigned.length})';
      }
      return 'Pending';
    }

    return status.isNotEmpty && status.toLowerCase() != 'confirmed' ? status : 'Scheduled';
  }

  // ==========================================
  // CopyWith & Utility Methods
  // ==========================================

  Event copyWith({
    String? id,
    String? title,
    DateTime? dateTime,
    String? startTime,
    String? endTime,
    String? location,
    String? status,
    Map<TeamRole, List<UserProfile>>? assignedMembers,
    UserProfile? worshipLeader,
    List<Song>? fastSongs,
    List<Song>? slowSongs,
    List<String>? youtubeLinks,
    Set<String>? seenUserIds,
    Set<String>? confirmedUserIds,
    Set<String>? declinedUserIds,
  }) {
    return Event(
      id: id ?? this.id,
      title: title ?? this.title,
      dateTime: dateTime ?? this.dateTime,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      location: location ?? this.location,
      status: status ?? this.status,
      assignedMembers: assignedMembers ?? this.assignedMembers,
      worshipLeader: worshipLeader ?? this.worshipLeader,
      fastSongs: fastSongs ?? this.fastSongs,
      slowSongs: slowSongs ?? this.slowSongs,
      youtubeLinks: youtubeLinks ?? this.youtubeLinks,
      seenUserIds: seenUserIds ?? this.seenUserIds,
      confirmedUserIds: confirmedUserIds ?? this.confirmedUserIds,
      declinedUserIds: declinedUserIds ?? this.declinedUserIds,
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
          setEquals(confirmedUserIds, other.confirmedUserIds) &&
          setEquals(declinedUserIds, other.declinedUserIds);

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
      confirmedUserIds.hashCode ^
      declinedUserIds.hashCode;

  @override
  String toString() {
    return 'Event(id: $id, title: $title, dateTime: $dateTime, location: $location, worshipLeader: ${worshipLeader?.name}, fastSongsCount: ${fastSongs.length}, slowSongsCount: ${slowSongs.length})';
  }
}
