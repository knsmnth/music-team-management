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

  /// Factory constructor to parse JSON data safely.
  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => TeamRole.values.firstWhere(
                    (role) => role.name == e,
                    orElse: () => TeamRole.singer,
                  ))
              .toSet() ??
          {},
      profileImageUrl: json['profileImageUrl'] as String?,
    );
  }

  /// Converts the model back into a JSON map.
  @override
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'roles': roles.map((role) => role.name).toList(),
      'profileImageUrl': profileImageUrl,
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
