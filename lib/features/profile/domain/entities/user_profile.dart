import 'package:flutter/foundation.dart';
import 'team_role.dart';

@immutable
class UserProfile {
  final String id;
  final String name;
  final String email;
  final Set<TeamRole> roles;
  final String? profileImageUrl;

  const UserProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.roles,
    this.profileImageUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'] as List<dynamic>? ?? [];
    final parsedRoles = rawRoles
        .map((r) => TeamRole.fromString(r.toString()))
        .whereType<TeamRole>()
        .toSet();

    return UserProfile(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roles: parsedRoles,
      profileImageUrl: json['profile_image_url'] as String? ?? json['profileImageUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'roles': roles.map((r) => r.name).toList(),
      'profile_image_url': profileImageUrl,
    };
  }

  // Permission Getters
  
  /// Admin account check - full access to every function with no restrictions
  bool get isAdmin => email.trim().toLowerCase() == 'admin@church.org' || name.toLowerCase().contains('admin');

  /// Check if user has Pastor title
  bool get isPastor => isAdmin || roles.contains(TeamRole.pastor);

  /// Music Director title check (or Admin)
  bool get isMusicDirector => isAdmin || roles.contains(TeamRole.musicDirector);

  /// Worship Leader title check
  bool get isWorshipLeader => isAdmin || roles.contains(TeamRole.worshipLeader);

  /// Emcee title check
  bool get isEmcee => isAdmin || roles.contains(TeamRole.emcee);

  /// Singer title check (includes Singers, Back-up Singers, and Worship Leaders)
  bool get isSinger => isAdmin || roles.contains(TeamRole.singer) || roles.contains(TeamRole.worshipLeader) || roles.contains(TeamRole.backUpSingers);

  /// Check if profile has any assigned duty title
  bool get hasAssignedRole => isAdmin || roles.isNotEmpty;

  /// First name helper for greetings
  String get firstName {
    if (name.isEmpty) return 'Member';
    return name.trim().split(' ').first;
  }

  /// Helper to check if they have any instrumentalist title assigned.
  bool get isInstrumentalist => isAdmin || roles.any((role) =>
      role == TeamRole.electricGuitarist ||
      role == TeamRole.acousticGuitarist ||
      role == TeamRole.leadGuitarist ||
      role == TeamRole.rhythmGuitarist ||
      role == TeamRole.bassist ||
      role == TeamRole.drummer ||
      role == TeamRole.keyboardist);

  /// Convenience getters
  bool get canCreateEvents => isAdmin || isMusicDirector;
  bool get canAssignRoles => isAdmin || isMusicDirector;
  bool get canAddSongs => isAdmin || isMusicDirector;
  bool get canEditSongs => isAdmin || isMusicDirector;
  bool get canDeleteSongs => isAdmin || isMusicDirector;
  bool get canCreateSetlist => isAdmin || isMusicDirector || isWorshipLeader || isSinger || isEmcee;

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    Set<TeamRole>? roles,
    String? profileImageUrl,
    bool clearProfileImageUrl = false,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      roles: roles ?? this.roles,
      profileImageUrl:
          clearProfileImageUrl ? null : (profileImageUrl ?? this.profileImageUrl),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UserProfile &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          name == other.name &&
          email == other.email &&
          setEquals(roles, other.roles) &&
          profileImageUrl == other.profileImageUrl;

  @override
  int get hashCode =>
      id.hashCode ^
      name.hashCode ^
      email.hashCode ^
      roles.hashCode ^
      profileImageUrl.hashCode;

  @override
  String toString() {
    return 'UserProfile(id: $id, name: $name, email: $email, roles: $roles, profileImageUrl: $profileImageUrl)';
  }
}
