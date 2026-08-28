enum TeamRole {
  pastor,
  musicDirector,
  worshipLeader,
  singer,
  backUpSingers,
  drummer,
  acousticGuitarist,
  electricGuitarist,
  leadGuitarist,
  rhythmGuitarist,
  bassist,
  keyboardist,
  emcee,
  mediaOperator,
  challengeAndOffering,
  member,
  offertoryPresentation;

  String get displayName {
    switch (this) {
      case TeamRole.pastor:
        return 'Pastor';
      case TeamRole.musicDirector:
        return 'Music Director';
      case TeamRole.worshipLeader:
        return 'Worship Leader';
      case TeamRole.singer:
        return 'Singer';
      case TeamRole.backUpSingers:
        return 'Back-up Singers';
      case TeamRole.drummer:
        return 'Drummer';
      case TeamRole.acousticGuitarist:
        return 'Acoustic Guitarist';
      case TeamRole.electricGuitarist:
        return 'Electric Guitarist';
      case TeamRole.leadGuitarist:
        return 'Lead Guitarist';
      case TeamRole.rhythmGuitarist:
        return 'Rhythm Guitarist';
      case TeamRole.bassist:
        return 'Bassist';
      case TeamRole.keyboardist:
        return 'Keyboardist';
      case TeamRole.emcee:
        return 'Emcee';
      case TeamRole.mediaOperator:
        return 'Media Operator';
      case TeamRole.challengeAndOffering:
        return 'Challenge and Offering';
      case TeamRole.member:
        return 'Member';
      case TeamRole.offertoryPresentation:
        return 'Offertory Presentation';
    }
  }

  /// Departmental position helper
  bool get isDepartmental => this == TeamRole.offertoryPresentation;

  /// Check if this duty is a vocal/singer duty
  bool get isSingerSubset => this == TeamRole.singer || this == TeamRole.worshipLeader || this == TeamRole.backUpSingers;

  /// Helper to safely parse string to TeamRole enum
  static TeamRole? fromString(String roleName) {
    final clean = roleName.replaceAll(' ', '').replaceAll('_', '').replaceAll('&', 'and').toLowerCase();
    for (final role in TeamRole.values) {
      if (role.name.toLowerCase() == clean ||
          role.displayName.replaceAll(' ', '').replaceAll('&', 'and').toLowerCase() == clean) {
        return role;
      }
    }
    if (clean == 'backupsingers' || clean == 'backupsinger' || clean == 'backupvocal' || clean == 'backups') return TeamRole.backUpSingers;
    if (clean == 'guitarist' || clean == 'electricguitar') return TeamRole.electricGuitarist;
    if (clean == 'leadguitar') return TeamRole.leadGuitarist;
    if (clean == 'rhythmguitar') return TeamRole.rhythmGuitarist;
    if (clean == 'acousticguitar') return TeamRole.acousticGuitarist;
    if (clean == 'songleader') return TeamRole.worshipLeader;
    if (clean == 'vocal' || clean == 'vocals') return TeamRole.singer;
    if (clean == 'media' || clean == 'mediaop') return TeamRole.mediaOperator;
    if (clean == 'offering' || clean == 'challengeoffering' || clean == 'challengeandoffering') return TeamRole.challengeAndOffering;
    if (clean == 'offertory' || clean == 'offertorydept') return TeamRole.offertoryPresentation;
    if (clean == 'mc' || clean == 'host') return TeamRole.emcee;
    return null;
  }
}

/// Departments for Offertory Presentation
class ChurchDepartment {
  static const String youth = "Youth Department";
  static const String mens = "Men's Department";
  static const String womens = "Women's Department";
  static const String youngAdults = "Young-Adult's Department";

  static const List<String> all = [
    youth,
    mens,
    womens,
    youngAdults,
  ];
}
