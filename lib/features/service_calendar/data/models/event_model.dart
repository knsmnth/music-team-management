import '../../../profile/data/models/user_profile_model.dart';
import '../../../profile/domain/entities/team_role.dart';
import '../../../profile/domain/entities/user_profile.dart';
import '../../../song_library/data/models/song_model.dart';
import '../../../song_library/domain/entities/song.dart';
import '../../domain/entities/event.dart';

class EventModel extends Event {
  const EventModel({
    required super.id,
    required super.title,
    required super.dateTime,
    required super.location,
    required super.assignedMembers,
    super.worshipLeader,
    required super.fastSongs,
    required super.slowSongs,
    required super.youtubeLinks,
    required super.seenUserIds,
    required super.confirmedUserIds,
  });

  /// Factory constructor to parse JSON data.
  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      dateTime: json['dateTime'] != null
          ? DateTime.parse(json['dateTime'] as String)
          : DateTime.now(),
      location: json['location'] as String? ?? '',
      assignedMembers: (json['assignedMembers'] as Map<String, dynamic>?)?.map(
            (key, value) {
              final role = TeamRole.values.firstWhere(
                (r) => r.name == key,
                orElse: () => TeamRole.singer,
              );
              final usersList = (value as List<dynamic>?)
                      ?.map((u) => UserProfileModel.fromJson(u as Map<String, dynamic>))
                      .toList() ??
                  [];
              return MapEntry(role, usersList);
            },
          ) ??
          {},
      worshipLeader: json['worshipLeader'] != null
          ? UserProfileModel.fromJson(json['worshipLeader'] as Map<String, dynamic>)
          : null,
      fastSongs: (json['fastSongs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      slowSongs: (json['slowSongs'] as List<dynamic>?)
              ?.map((s) => SongModel.fromJson(s as Map<String, dynamic>))
              .toList() ??
          [],
      youtubeLinks: (json['youtubeLinks'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      seenUserIds: (json['seenUserIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toSet() ??
          {},
      confirmedUserIds: (json['confirmedUserIds'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toSet() ??
          {},
    );
  }

  /// Converts the model back into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'dateTime': dateTime.toIso8601String(),
      'location': location,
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
    };
  }

  /// Creates a model from a domain entity.
  factory EventModel.fromEntity(Event entity) {
    return EventModel(
      id: entity.id,
      title: entity.title,
      dateTime: entity.dateTime,
      location: entity.location,
      assignedMembers: entity.assignedMembers,
      worshipLeader: entity.worshipLeader,
      fastSongs: entity.fastSongs,
      slowSongs: entity.slowSongs,
      youtubeLinks: entity.youtubeLinks,
      seenUserIds: entity.seenUserIds,
      confirmedUserIds: entity.confirmedUserIds,
    );
  }
}
