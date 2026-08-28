import '../../domain/entities/team_role.dart';
import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.name,
    required super.email,
    required super.roles,
    super.profileImageUrl,
  });

  /// Factory constructor to parse JSON data safely from Supabase / API.
  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => TeamRole.fromString(e.toString()))
              .whereType<TeamRole>()
              .toSet() ??
          {},
      profileImageUrl: json['profile_image_url'] as String? ?? json['profileImageUrl'] as String?,
    );
  }

  /// Converts the model back into a standard JSON map.
  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'roles': roles.map((role) => role.name).toList(),
      'profileImageUrl': profileImageUrl,
      'profile_image_url': profileImageUrl,
    };
  }

  /// Map format formatted for Supabase postgres table
  Map<String, dynamic> toSupabaseJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'roles': roles.map((role) => role.name).toList(),
      'profile_image_url': profileImageUrl,
    };
  }

  /// Creates a model from a domain entity.
  factory UserProfileModel.fromEntity(UserProfile entity) {
    return UserProfileModel(
      id: entity.id,
      name: entity.name,
      email: entity.email,
      roles: entity.roles,
      profileImageUrl: entity.profileImageUrl,
    );
  }
}
