import '../../../profile/data/models/user_profile_model.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../song_library/data/models/song_model.dart';
import '../../domain/entities/event.dart';

class EventModel extends Event {
  const EventModel({
    required super.id,
    required super.title,
    required super.dateTime,
    super.startTime = '9:00 AM',
    super.endTime = '11:30 AM',
    required super.location,
    super.status = 'Scheduled',
    required super.assignedMembers,
    super.worshipLeader,
    super.fastSongs = const [],
    super.slowSongs = const [],
    super.youtubeLinks = const [],
    super.seenUserIds = const {},
    super.confirmedUserIds = const {},
    super.declinedUserIds = const {},
  });

  /// Factory constructor to parse JSON data from Supabase or APIs.
  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Parse assignedMembers
    final rawAssignments = json['assigned_members'] ?? json['assignedMembers'];
    Map<TeamRole, List<UserProfile>> assignedMap = {};
    Set<String> parsedConfirmed = {};
    Set<String> parsedDeclined = {};
    Set<String> parsedSeen = {};

    if (rawAssignments is Map<String, dynamic>) {
      rawAssignments.forEach((roleKey, usersVal) {
        if (roleKey == '_confirmed_user_ids' && usersVal is List) {
          parsedConfirmed = usersVal.map((e) => e.toString()).toSet();
        } else if (roleKey == '_declined_user_ids' && usersVal is List) {
          parsedDeclined = usersVal.map((e) => e.toString()).toSet();
        } else if (roleKey == '_seen_user_ids' && usersVal is List) {
          parsedSeen = usersVal.map((e) => e.toString()).toSet();
        } else {
          final role = TeamRole.fromString(roleKey);
          if (role != null && usersVal is List) {
            final users = usersVal
                .map((u) => u is Map<String, dynamic>
                    ? UserProfileModel.fromJson(u)
                    : UserProfile(id: u.toString(), name: u.toString(), email: '', roles: {role}))
                .toList();
            assignedMap[role] = users;
          }
        }
      });
    }

    final rawSeen = json['seen_user_ids'] ?? json['seenUserIds'];
    final rawConfirmed = json['confirmed_user_ids'] ?? json['confirmedUserIds'];
    final rawDeclined = json['declined_user_ids'] ?? json['declinedUserIds'];

    final finalConfirmed = {
      if (rawConfirmed is List) ...rawConfirmed.map((e) => e.toString()),
      ...parsedConfirmed,
    };
    final finalDeclined = {
      if (rawDeclined is List) ...rawDeclined.map((e) => e.toString()),
      ...parsedDeclined,
    };
    final finalSeen = {
      if (rawSeen is List) ...rawSeen.map((e) => e.toString()),
      ...parsedSeen,
    };

    return EventModel(
      id: json['id']?.toString() ?? '',
      title: json['title'] as String? ?? 'Worship Service',
      dateTime: json['event_date'] != null
          ? DateTime.tryParse(json['event_date'].toString()) ?? DateTime.now()
          : (json['dateTime'] != null
              ? DateTime.tryParse(json['dateTime'].toString()) ?? DateTime.now()
              : DateTime.now()),
      startTime: (json['start_time'] ?? json['startTime'] ?? '9:00 AM') as String,
      endTime: (json['end_time'] ?? json['endTime'] ?? '11:30 AM') as String,
      location: (json['location'] ?? 'Main Sanctuary') as String,
      status: (json['status'] ?? 'Scheduled') as String,
      assignedMembers: assignedMap,
      worshipLeader: json['worshipLeader'] != null
          ? UserProfileModel.fromJson(json['worshipLeader'] as Map<String, dynamic>)
          : null,
      fastSongs: (json['fastSongs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s as Map<String, dynamic>))
              .toList() ??
          const [],
      slowSongs: (json['slowSongs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s as Map<String, dynamic>))
              .toList() ??
          const [],
      youtubeLinks: (json['youtubeLinks'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const [],
      seenUserIds: finalSeen,
      confirmedUserIds: finalConfirmed,
      declinedUserIds: finalDeclined,
    );
  }

  static String sanitizeUuid(String rawId) {
    if (rawId.isEmpty) return '11111111-1111-4111-a111-111111111111';
    final uuidRegex = RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');
    if (uuidRegex.hasMatch(rawId)) return rawId;
    if (rawId == 'event_001' || rawId == '1') return '11111111-1111-4111-a111-111111111111';
    if (rawId == 'event_002' || rawId == '2') return '22222222-2222-4222-a222-222222222222';
    if (rawId == 'event_003' || rawId == '3') return '33333333-3333-4333-a333-333333333333';
    final hex = rawId.hashCode.abs().toRadixString(16).padLeft(12, '0');
    final paddedHex = hex.length > 12 ? hex.substring(0, 12) : hex;
    return '00000000-0000-4000-a000-$paddedHex';
  }

  /// Converts the model to Supabase table column mapping
  Map<String, dynamic> toSupabaseJson() {
    final validUuid = sanitizeUuid(id);
    final assignedJson = assignedMembers.map(
      (key, value) => MapEntry(
        key.name,
        value.map((u) => UserProfileModel.fromEntity(u).toJson()).toList(),
      ),
    );

    final Map<String, dynamic> fullAssignedMap = Map<String, dynamic>.from(assignedJson);
    fullAssignedMap['_confirmed_user_ids'] = confirmedUserIds.toList();
    fullAssignedMap['_declined_user_ids'] = declinedUserIds.toList();
    fullAssignedMap['_seen_user_ids'] = seenUserIds.toList();

    final map = <String, dynamic>{
      'id': validUuid,
      'title': title,
      'event_date': dateTime.toIso8601String(),
      'start_time': startTime,
      'end_time': endTime,
      'location': location,
      'status': status,
      'assigned_members': fullAssignedMap,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (worshipLeader != null) {
      map['worship_leader_id'] = sanitizeUuid(worshipLeader!.id);
    }

    return map;
  }

  /// Converts the model back into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'dateTime': dateTime.toIso8601String(),
      'startTime': startTime,
      'endTime': endTime,
      'location': location,
      'status': status,
      'assignedMembers': assignedMembers.map(
        (key, value) => MapEntry(
          key.name,
          value.map((u) => UserProfileModel.fromEntity(u).toJson()).toList(),
        ),
      ),
      'worshipLeader': worshipLeader != null
          ? UserProfileModel.fromEntity(worshipLeader!).toJson()
          : null,
      'fastSongs': fastSongs.map((s) => SongModel.fromEntity(s).toJson()).toList(),
      'slowSongs': slowSongs.map((s) => SongModel.fromEntity(s).toJson()).toList(),
      'youtubeLinks': youtubeLinks,
      'seenUserIds': seenUserIds.toList(),
      'confirmedUserIds': confirmedUserIds.toList(),
      'declinedUserIds': declinedUserIds.toList(),
    };
  }

  /// Creates a model from a domain entity.
  factory EventModel.fromEntity(Event entity) {
    return EventModel(
      id: entity.id,
      title: entity.title,
      dateTime: entity.dateTime,
      startTime: entity.startTime,
      endTime: entity.endTime,
      location: entity.location,
      status: entity.status,
      assignedMembers: entity.assignedMembers,
      worshipLeader: entity.worshipLeader,
      fastSongs: entity.fastSongs,
      slowSongs: entity.slowSongs,
      youtubeLinks: entity.youtubeLinks,
      seenUserIds: entity.seenUserIds,
      confirmedUserIds: entity.confirmedUserIds,
      declinedUserIds: entity.declinedUserIds,
    );
  }
}
