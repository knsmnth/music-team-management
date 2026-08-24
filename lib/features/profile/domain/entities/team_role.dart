enum TeamRole {
  musicDirector,
  singer,
  worshipLeader,
  guitarist,
  acousticGuitarist,
  bassist,
  drummer,
  keyboardist;

  String get displayName {
    switch (this) {
      case TeamRole.musicDirector:
        return 'Music Director';
      case TeamRole.singer:
        return 'Singer';
      case TeamRole.worshipLeader:
        return 'Worship Leader';
      case TeamRole.guitarist:
        return 'Electric Guitarist';
      case TeamRole.acousticGuitarist:
        return 'Acoustic Guitarist';
      case TeamRole.bassist:
        return 'Bassist';
      case TeamRole.drummer:
        return 'Drummer';
      case TeamRole.keyboardist:
        return 'Keyboardist';
    }
  }

  /// Check if this role is a singer or a subset of it (like Worship Leader)
  bool get isSingerSubset => this == TeamRole.singer || this == TeamRole.worshipLeader;

  /// Helper to safely parse string to TeamRole enum
  static TeamRole? fromString(String roleName) {
    for (final role in TeamRole.values) {
      if (role.name.toLowerCase() == roleName.toLowerCase()) {
        return role;
      }
    }
    return null;
  }
}
